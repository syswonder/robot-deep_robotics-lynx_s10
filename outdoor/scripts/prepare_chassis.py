#!/usr/bin/env python3
"""Operator CLI for the chassis primitive."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'primitives/primitive-lynx_chassis'))
from lynx_chassis.prepare import main

if __name__ == '__main__':
    sys.exit(main())
