import os
import sys
import subprocess

backend_dir = r"c:\Users\ISLEM DJ\Documents\smart_hospital\backend_ml"
os.chdir(backend_dir)
subprocess.run([sys.executable, "app.py"])
