
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 01: Environment Verification

import sys
import yfinance as yf
import pandas as pd
import numpy as np
import requests
import lxml
from pathlib import Path

print("All libraries imported successfully.")
print("Python version:", sys.version)
print("Pandas version:", pd.__version__)
print("NumPy version:", np.__version__)
print("Yahoo Finance version:", yf.__version__)
print("Requests version:", requests.__version__)
print("LXML version:", lxml.__version__)
print("Current directory:", Path.cwd())
