#!/bin/bash
# The isolated proof of the EXPANDED-PREFIX parse law (law 13, the
# XP-10 launch-1 root cause): a word whose leading token comes from
# ${var:+NAME=value} in a command prefix is never re-classified as an
# assignment after that expansion -- it becomes the COMMAND word, the
# intended command becomes its argument, and bash reports
# "NAME=value: command not found" (rc=127). Proven live on the rig
# 2026-12-28 (seat1.log: "line 87: VLLM_TEST_XPU_SEAT_ARMS=a1:
# command not found", bash 5.2.21); this probe proves the class + the
# fixed standalone form on the host bashes (MSYS + WSL2).
set -u
echo "bash $BASH_VERSION"

probe() {  # probe <label> <arms-value>
  local label=$1 arms=$2 rc=0 out
  out=$({ ${arms:+VLLM_TEST_XPU_SEAT_ARMS=$arms} bash -c 'echo RUN'; } 2>&1) || rc=$?
  case $rc:$out in
    127:*"VLLM_TEST_XPU_SEAT_ARMS=$arms"*"command not found"*)
      echo "$label rc=$rc CLASS-ARMED (the expanded word became the command)";;
    "0:RUN")
      echo "$label rc=$rc RUN (the empty expansion leaves no word)";;
    *)
      echo "$label rc=$rc out=[$out] UNEXPECTED";;
  esac
}
probe "expanded-prefix arms=a1:" a1
probe "expanded-prefix arms=empty:" ""

fixed() {  # fixed <label> <arms-value>
  local label=$1 arms=$2 rc=0 out
  if [ -n "$arms" ]; then
    export VLLM_TEST_XPU_SEAT_ARMS=$arms
  else
    unset VLLM_TEST_XPU_SEAT_ARMS
  fi
  out=$({ bash -c 'echo "KNOB=[${VLLM_TEST_XPU_SEAT_ARMS-}]"'; } 2>&1) || rc=$?
  case $rc:$out in
    "0:KNOB=[$arms]")
      echo "$label rc=$rc KNOB=[$arms] (the standalone form delivers)";;
    *)
      echo "$label rc=$rc out=[$out] UNEXPECTED";;
  esac
}
fixed "standalone-export arms=a1:" a1
fixed "standalone-unset arms=empty:" ""
