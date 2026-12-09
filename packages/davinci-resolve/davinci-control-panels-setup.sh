#!/bin/sh
# DaVinci Control Panels Setup, with the Qt platform plugin it needs preloaded

export LD_PRELOAD="libQt6XcbQpa.so.6"
exec "/opt/resolve/DaVinci Control Panels Setup/DaVinci Control Panels Setup"
