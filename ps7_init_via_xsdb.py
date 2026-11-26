"""PS7 Init & Register Verification via xsdb"""

import re
import sys
import time
import subprocess
import os
from pathlib import Path


class Config:
    #XSDB_PATH = r"c:\Xilinx\Vivado\2024.2\bin\xsdb.bat"
    XSDB_PATH = r"/tools/Xilinx/Vivado/2024.2/bin/xsdb"
    PROJECT_DIR = os.path.dirname(os.path.abspath(__file__))


class XSDBSession:
    _SENTINEL = "##DONE##"

    def __init__(self, cfg: Config):
        self.cfg = cfg
        self._proc = None
        self.ps7_init_tcl = None

    def find_ps7_init_tcl(self) -> bool:
        candidates = list(Path(self.cfg.PROJECT_DIR).glob("**/ps7_init.tcl"))
        if not candidates:
            print(f"[✗] ps7_init.tcl nicht gefunden")
            return False
        
        # Präferenz für P_DigSig_Audio_Filter.gen
        for path in candidates:
            if "P_DigSig_Audio_Filter.gen" in str(path):
                self.ps7_init_tcl = str(path)
                print(f"[✓] ps7_init.tcl gefunden")
                return True
        
        self.ps7_init_tcl = str(candidates[0])
        return True

    def open(self):
        self._proc = subprocess.Popen(
            [self.cfg.XSDB_PATH],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            bufsize=1,
        )
        
        init_tcl = "connect\ntargets -set -filter {name =~ \"APU*\"}\nputs ##DONE##\n"
        self._proc.stdin.write(init_tcl)
        self._proc.stdin.flush()
        
        try:
            self._wait_sentinel(timeout=10)
            print("[✓] xsdb verbunden, APU-Target gesetzt")
            return True
        except TimeoutError:
            print("[✗] Verbindungsfehler")
            return False

    def _wait_sentinel(self, timeout: float = 5.0):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            line = self._proc.stdout.readline()
            if line and line.rstrip() == self._SENTINEL:
                return
        raise TimeoutError()

    def _execute(self, cmd: str, timeout: float = 5.0) -> list:
        if self._proc is None or self._proc.poll() is not None:
            raise RuntimeError("xsdb-Prozess nicht aktiv")
        
        self._proc.stdin.write(f"{cmd}\nputs {self._SENTINEL}\n")
        self._proc.stdin.flush()
        
        lines = []
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            line = self._proc.stdout.readline()
            if not line:
                break
            line = line.rstrip()
            if line == self._SENTINEL:
                return lines
            lines.append(line)
        
        raise TimeoutError(f"Timeout bei: {cmd}")

    def source_ps7_init(self) -> bool:
        try:
            self._execute(f"source {self.ps7_init_tcl}", timeout=15)
            print("[✓] ps7_init.tcl sourced")
            return True
        except Exception as e:
            print(f"[✗] source fehler: {e}")
            return False

    def ps7_init(self) -> bool:
        try:
            self._execute("ps7_init", timeout=10)
            print("[✓] ps7_init ausgeführt")
            return True
        except Exception as e:
            print(f"[✗] ps7_init fehler: {e}")
            return False

    def ps7_post_config(self) -> bool:
        try:
            self._execute("ps7_post_config", timeout=10)
            print("[✓] ps7_post_config ausgeführt")
            return True
        except Exception as e:
            print(f"[✗] ps7_post_config fehler: {e}")
            return False

    def write_and_verify(self, addr: int, expected: int) -> bool:
        try:
            self._execute(f"mwr -force 0x{addr:08X} 0x{expected:X}", timeout=5)
            time.sleep(0.1)
            
            result = self._execute(f"puts [mrd -force -value 0x{addr:08X} 1]", timeout=5)
            readback = int(result[0], 16) if result and result[0] else None
            
            if readback == expected:
                print(f"[✓] 0x{addr:08X} = 0x{expected:X}")
                return True
            else:
                print(f"[!] 0x{addr:08X}: erwartet=0x{expected:X}, gelesen=0x{readback:X}")
                return False
        except Exception as e:
            print(f"[✗] 0x{addr:08X}: {e}")
            return False

    def close(self):
        if self._proc and self._proc.poll() is None:
            try:
                self._proc.stdin.write("disconnect\nexit\n")
                self._proc.stdin.flush()
                self._proc.wait(timeout=3)
            except Exception:
                self._proc.kill()
        print("[✓] xsdb Session beendet")


def main():
    cfg = Config()
    session = XSDBSession(cfg)
    
    print("=" * 50)
    print("PS7 Init & Register Verification")
    print("=" * 50)
    
    if not session.find_ps7_init_tcl():
        return False
    if not session.open():
        return False
    
    time.sleep(0.3)
    
    if not session.source_ps7_init():
        session.close()
        return False
    if not session.ps7_init():
        session.close()
        return False
    if not session.ps7_post_config():
        session.close()
        return False
    
    time.sleep(0.3)
    
    print("\nRegister-Verifikation:")
    regs = [
        (0x43C20020, 0x4),
        (0x43C30020, 0x4),
        (0x43C20008, 0x9),  # Korrekt: 0x9
        (0x43C30008, 0x9),  # Korrekt: 0x9
    ]
    
    success = sum(session.write_and_verify(addr, val) for addr, val in regs)
    print(f"\n{success}/{len(regs)} Register erfolgreich")
    print("=" * 50)
    
    session.close()
    return success == len(regs)


if __name__ == "__main__":
    try:
        success = main()
        sys.exit(0 if success else 1)
    except KeyboardInterrupt:
        print("\n[Info] Abgebrochen")
        sys.exit(1)