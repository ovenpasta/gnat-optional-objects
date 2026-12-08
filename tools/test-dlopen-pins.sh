#!/bin/bash
# Test of the interference check of optional objects (System.Optional_Pins)
# when the tasking run time is loaded by dlopen after the first pin
# (review7 B4): an Ada main program without tasking, linked with the shared
# run time, uses pins (the sequential mode is chosen), then loads an Ada
# shared library that uses tasking. System.Tasking.Initialization (linker
# constructor of libgnarl) calls __gnat_optional_pins_tasking_init, which
# switches to the shared mode and moves the pins of the main thread.
#
#   m1: the main program pins and unpins once before dlopen; then two tasks
#       of the library interfere (one holds a pin on a library-level object
#       that the other one releases): Program_Error in the releasing task.
#   m2: the main program holds a pin (taken in the sequential mode) across
#       dlopen; a task of the library calls back the main program to
#       release the pinned object: Program_Error in that task, the object
#       is still valid afterwards, and Pin_Count/Pins_In_Use are balanced.
#   m3: no pin before dlopen (the mode is chosen after it): as m1.
#   m4: (review 8 R1/R2) a foreign (C) thread dlopens the library while
#       the main thread holds a pin taken in the sequential mode; then the
#       main thread keeps using optional objects: no exception, balanced.
#   m5: (review 8 R1) as m4, but the main thread pins and unpins in a loop
#       while the C thread dlopens (run 300 times: the switch used to race
#       with the main thread, Storage_Error in Unpin 3 times in 800).
#   f1-f4: (review 8 R3) foreign (C) threads in a program without the
#       tasking run time: threads run one after another, the first optional
#       operation in the main thread or in a C thread, threads run
#       concurrently, a C thread that releases its own object while the
#       main thread holds an unrelated pin: no exception; and C threads that
#       release an object pinned by the main thread: Program_Error in the C
#       threads (the pins of the main thread are seen).
#
# With a tasking run time that does not call the switch (an older libgnarl),
# the expected outcome is instead Program_Error "optional objects used
# before the tasking run time was loaded" in the library (FALLBACK=1).
#
# Usage: tools/test-dlopen-pins.sh [-k]
#   -k  keep the build directory
# Environment: RTSLIB=<dir> runs the programs with LD_LIBRARY_PATH=<dir>
# (a directory with other libgnat-16.so/libgnarl-16.so); FALLBACK=1 expects
# the fallback outcome. Uses the installed compiler (gcc/install).
# Exits non-zero if a case fails.

set -u

ROOT=${GNAT_OPT_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
export PATH=$ROOT/gcc/install/bin:$PATH
AL=$(dirname "$(gcc -print-libgcc-file-name)")/adalib

KEEP=0
if [ "${1:-}" = "-k" ]; then
  KEEP=1
fi

W=$(mktemp -d "${TMPDIR:-/tmp}/dlopen-pins.XXXXXX")
if [ $KEEP -eq 0 ]; then
  trap 'rm -rf "$W"' EXIT
else
  echo "build directory: $W"
fi
cd "$W" || exit 1

cat > l.ads <<'EOF'
with System;
package L is
   procedure Run;
   pragma Export (C, Run, "l_run");
   procedure Call_From_Task (F : System.Address);
   pragma Export (C, Call_From_Task, "l_call_from_task");
end L;
EOF

cat > l.adb <<'EOF'
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO;    use Ada.Text_IO;
package body L is
   type Arr is array (1 .. 64) of Integer;
   type Rec is record A : Arr := (others => 1); end record;
   X : null or Rec;

   protected Gate is
      procedure Pinned; entry Wait_Pinned; procedure Open; entry Wait;
   private
      P, O : Boolean := False;
   end Gate;
   protected body Gate is
      procedure Pinned is begin P := True; end Pinned;
      entry Wait_Pinned when P is begin P := False; end Wait_Pinned;
      procedure Open is begin O := True; end Open;
      entry Wait when O is begin O := False; end Wait;
   end Gate;

   procedure Use_A (A : in out Arr) is
   begin
      Gate.Pinned;
      Gate.Wait;
      A (5) := 42;
   exception
      when E : Program_Error =>
         Put_Line ("holder: " & Exception_Message (E));
         Gate.Open;
   end Use_A;

   procedure Run is
   begin
      begin
         X := (others => <>);
      exception
         when E : Program_Error =>
            Put_Line ("library: " & Exception_Message (E));
      end;

      declare
         task H;
         task body H is
         begin
            Use_A (X.A);
         exception
            when E : Program_Error =>
               Put_Line ("holder: " & Exception_Message (E));
         end H;

         task R;
         task body R is
         begin
            select
               Gate.Wait_Pinned;

               begin
                  X := null;
                  Put_Line
                    ("releaser: released (interference NOT detected)");
                  Gate.Open;
               exception
                  when E : Program_Error =>
                     Put_Line ("releaser: " & Exception_Message (E));
                     Gate.Open;
               end;
            or
               delay 5.0;
               Put_Line ("releaser: holder did not pin");
            end select;
         end R;
      begin
         null;
      end;
   end Run;

   procedure Call_From_Task (F : System.Address) is
      procedure Callback with Import, Convention => C, Address => F;
      task T;
      task body T is
      begin
         Callback;
      end T;
   begin
      null;
   end Call_From_Task;
end L;
EOF

# The main programs: no tasking, shared run time

cat > common.ads <<'EOF'
with System;
package Common is
   function dlopen (F : System.Address; Flags : Integer) return System.Address
     with Import, Convention => C;
   function dlsym (H, S : System.Address) return System.Address
     with Import, Convention => C;
   procedure Load;
   --  dlopen libl.so and call its initialization
   procedure Call (Name : String; Arg : System.Address := System.Null_Address);
end Common;
EOF

cat > common.adb <<'EOF'
with Ada.Text_IO; use Ada.Text_IO;
package body Common is
   use type System.Address;
   H : System.Address := System.Null_Address;
   procedure Load is
      F : aliased constant String := "./libl.so" & ASCII.NUL;
   begin
      H := dlopen (F'Address, 2);
      if H = System.Null_Address then
         Put_Line ("dlopen failed");
         return;
      end if;
      Call ("libinit");
   end Load;
   procedure Call (Name : String; Arg : System.Address := System.Null_Address)
   is
      S : aliased constant String := Name & ASCII.NUL;
      A : constant System.Address := dlsym (H, S'Address);
   begin
      if A = System.Null_Address then
         Put_Line ("no symbol " & Name);
         return;
      end if;
      declare
         procedure P0 with Import, Convention => C, Address => A;
         procedure P1 (X : System.Address)
           with Import, Convention => C, Address => A;
      begin
         if Arg = System.Null_Address then
            P0;
         else
            P1 (Arg);
         end if;
      end;
   end Call;
end Common;
EOF

cat > m1.adb <<'EOF'
with Ada.Text_IO; use Ada.Text_IO;
with Common;
with System.Optional_Pins;
procedure M1 is
   type Arr is array (1 .. 4) of Integer;
   type Rec is record A : Arr := (others => 1); end record;
   Y : null or Rec;
   procedure P (A : in out Arr) is
   begin
      A (1) := 2;
      Put_Line ("main: pinned, pins in use"
                & System.Optional_Pins.Pins_In_Use'Image);
   end P;
begin
   Y := (others => <>);
   P (Y.A);
   Common.Load;
   Common.Call ("l_run");
   Put_Line ("main: done");
end M1;
EOF

cat > m2.adb <<'EOF'
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO;    use Ada.Text_IO;
with Common;
with System.Optional_Pins;
procedure M2 is
   type Arr is array (1 .. 4) of Integer;
   type Rec is record A : Arr := (others => 1); end record;
   Y : null or Rec;

   procedure Release_Y with Convention => C;
   procedure Release_Y is
   begin
      Y := null;
      Put_Line ("library task: released (interference NOT detected)");
   exception
      when E : Program_Error =>
         Put_Line ("library task: " & Exception_Message (E));
   end Release_Y;

   procedure P (A : in out Arr) is
   begin
      Put_Line ("main: pinned, pins in use"
                & System.Optional_Pins.Pins_In_Use'Image
                & ", pin count" & System.Optional_Pins.Pin_Count'Image);
      Common.Load;
      Put_Line ("main: loaded, pins in use"
                & System.Optional_Pins.Pins_In_Use'Image
                & ", pin count" & System.Optional_Pins.Pin_Count'Image);
      Common.Call ("l_call_from_task", Release_Y'Address);
      A (1) := 2;   --  the block is still there
   end P;
begin
   Y := (others => <>);
   P (Y.A);
   Put_Line ("main: unpinned, pin count"
             & System.Optional_Pins.Pin_Count'Image
             & ", object " & (if Y = null then "null" else "set"));
   Y := null;
   Put_Line ("main: released");
end M2;
EOF

cat > m3.adb <<'EOF'
with Ada.Text_IO; use Ada.Text_IO;
with Common;
procedure M3 is
begin
   Common.Load;
   Common.Call ("l_run");
   Put_Line ("main: done");
end M3;
EOF

cat > dlthr.c <<'EOF'
#include <pthread.h>
#include <dlfcn.h>
#include <stdio.h>
static pthread_t t;
static void *body (void *p)
{
  void *h = dlopen ((const char *)p, RTLD_NOW | RTLD_GLOBAL);
  if (!h) { printf ("dlopen: %s\n", dlerror ()); return 0; }
  void (*init) (void) = (void (*)(void)) dlsym (h, "lib2init");
  if (init) init ();
  return 0;
}
void start_dlopen (const char *path) { pthread_create (&t, 0, body, (void *)path); }
void wait_dlopen (void) { pthread_join (t, 0); }
EOF

cat > m4.adb <<'EOF'
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line; use Ada.Command_Line;
with Ada.Exceptions; use Ada.Exceptions;
with Interfaces.C.Strings; use Interfaces.C.Strings;
with System.Optional_Pins; use System.Optional_Pins;
with GNAT.OS_Lib;
procedure M4 is
   type Arr is array (1 .. 4) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   procedure Start_Dlopen (P : chars_ptr);
   pragma Import (C, Start_Dlopen, "start_dlopen");
   procedure Wait_Dlopen;
   pragma Import (C, Wait_Dlopen, "wait_dlopen");
   procedure P (A : in out Arr) with No_Inline;
   procedure P (A : in out Arr) is
   begin
      A (1) := A (1) + 1;
   end P;
   procedure Hold (A : in out Arr) with No_Inline;
   procedure Hold (A : in out Arr) is
   begin
      Start_Dlopen (New_String ("./libl2.so"));
      Wait_Dlopen;
      A (2) := 0;
   end Hold;
   X : null or Rec := Rec'(others => <>);
   Y : null or Rec := Rec'(others => <>);
begin
   P (X.A);
   if Argument_Count = 0 then
      Hold (Y.A);
   else
      Start_Dlopen (New_String ("./libl2.so"));
      for I in 1 .. 200_000 loop
         P (X.A);
      end loop;
      Wait_Dlopen;
   end if;
   P (X.A);
   X := null;
   Y := null;
   Put_Line ("main: ok, pins in use" & Pins_In_Use'Image & ", pin count"
             & Pin_Count'Image);

   --  The tasking run time, loaded by dlopen in a foreign thread, hangs in
   --  the finalization of the environment task at the end of the program
   --  (also without optional objects: a stock defect), hence the exit here

   GNAT.OS_Lib.OS_Exit (0);
exception
   when E : others =>
      Put_Line ("main: " & Exception_Name (E) & " " & Exception_Message (E));
      GNAT.OS_Lib.OS_Exit (0);
end M4;
EOF
sed 's/M4/M5/g' m4.adb > m5.adb

cat > l2.ads <<'EOF'
--  A library with tasking whose elaboration starts no task (m4, m5)
package L2 is
   procedure Run;
   pragma Export (C, Run, "l2_run");
end L2;
EOF
cat > l2.adb <<'EOF'
with Ada.Text_IO; use Ada.Text_IO;
package body L2 is
   type Rec is record
      A : Integer := 1;
   end record;
   X : null or Rec;
   task type T;
   task body T is
   begin
      X := (A => 2);
   end T;
   procedure Run is
      W : T;
   begin
      null;
   end Run;
end L2;
EOF

cat > cthr.c <<'EOF'
#include <pthread.h>
extern void ada_work (int id);
static void *body (void *p) { ada_work ((int)(long)p); return 0; }
void start_threads (int n, int serial)
{
  pthread_t t[64];
  int i;
  for (i = 0; i < n; i++) {
    pthread_create (&t[i], 0, body, (void *)(long)(i + 1));
    if (serial) pthread_join (t[i], 0);
  }
  if (!serial) for (i = 0; i < n; i++) pthread_join (t[i], 0);
}
EOF

cat > work.ads <<'EOF'
package Work is
   Mode : Integer := 0;
   --  0: each thread uses its own object; 1: release its own object only;
   --  2: release Shared (pinned by the main thread)
   procedure Ada_Work (Id : Integer);
   pragma Export (C, Ada_Work, "ada_work");
   procedure Hold;
   --  Run 2 C threads one after the other while the main thread holds a
   --  pin on an object of its own (Mode 1) or on Shared (Mode 2)
end Work;
EOF
cat > work.adb <<'EOF'
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
package body Work is
   type Arr is array (1 .. 4) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   Shared : null or Rec;
   M      : null or Rec;
   procedure Start_Threads (N : Integer; Serial : Integer);
   pragma Import (C, Start_Threads, "start_threads");
   procedure Hold_A (A : in out Arr) is
   begin
      Start_Threads (2, 1);
      A (1) := 0;
   end Hold_A;
   procedure Hold is
   begin
      Shared := Rec'(others => <>);
      M := Rec'(others => <>);
      if Mode = 1 then
         Hold_A (M.A);
      else
         Hold_A (Shared.A);
      end if;
      Put_Line ("main: ok " & Boolean'Image (Shared = null));
   end Hold;
   procedure P (A : in out Arr) with No_Inline;
   procedure P (A : in out Arr) is
   begin
      A (1) := A (1) + 1;
   end P;
   procedure Ada_Work (Id : Integer) is
      X : null or Rec := Rec'(others => <>);
   begin
      case Mode is
         when 0 =>
            for I in 1 .. 1000 loop
               P (X.A);
            end loop;
            X := null;
         when 1 =>
            X := null;
         when others =>
            Shared := null;
      end case;
      Put_Line ("thread" & Id'Image & ": ok");
   exception
      when E : others =>
         Put_Line ("thread" & Id'Image & ": " & Exception_Name (E) & " "
                   & Exception_Message (E));
   end Ada_Work;
end Work;
EOF
cat > f1.adb <<'EOF'
with Ada.Command_Line; use Ada.Command_Line;
with Work;
procedure F1 is
   procedure Start_Threads (N : Integer; Serial : Integer);
   pragma Import (C, Start_Threads, "start_threads");
begin
   if Argument (1) = "main" then
      Work.Ada_Work (0);
   end if;
   Start_Threads (3, (if Argument (2) = "serial" then 1 else 0));
   Work.Ada_Work (100);
end F1;
EOF
cat > f4.adb <<'EOF'
with Ada.Command_Line; use Ada.Command_Line;
with Work;
procedure F4 is
begin
   Work.Mode := (if Argument (1) = "own" then 1 else 2);
   Work.Hold;
end F4;
EOF

{
  gcc -c -gnatX0 -gnatws -g -fPIC l.adb &&
  gnatbind -n -Llib -shared l.ali &&
  gcc -c -g -fPIC b~l.adb &&
  gcc -shared -o libl.so l.o b~l.o -L"$AL" -lgnarl -lgnat -Wl,-rpath,"$AL" &&
  for m in m1 m2 m3; do
    gnatmake -q -gnatX0 -gnatws -g $m.adb -bargs -shared \
      -largs -ldl -Wl,-rpath,"$AL" || exit 1
  done &&
  gcc -c -gnatX0 -gnatws -g -fPIC l2.adb &&
  gnatbind -n -Llib2 -shared l2.ali &&
  gcc -c -g -fPIC b~l2.adb &&
  gcc -shared -o libl2.so l2.o b~l2.o -L"$AL" -lgnarl -lgnat \
    -Wl,-rpath,"$AL" &&
  gcc -c -g dlthr.c && gcc -c -g cthr.c &&
  for m in m4 m5; do
    gnatmake -q -gnatX0 -gnatws -g $m.adb -bargs -shared \
      -largs dlthr.o -ldl -lpthread -Wl,-rpath,"$AL" || exit 1
  done &&
  for m in f1 f4; do
    gnatmake -q -gnatX0 -gnatws -g $m.adb -largs cthr.o -lpthread || exit 1
  done
} > build.log 2>&1 || { echo "BUILD FAILED"; cat build.log; exit 1; }

fail=0

# check NAME EXPECTED-OUTPUT [ARGUMENTS] (the output is sorted if SORT=1)
check () {
  local name=$1 expected=$2 out
  shift 2
  out=$(cd "$W" && ${RTSLIB:+env LD_LIBRARY_PATH=$RTSLIB} timeout 60 \
        "./$name" "$@" 2>&1)
  local status=$?
  if [ -n "${SORT:-}" ]; then
    out=$(printf '%s\n' "$out" | sort)
  fi
  if [ $status -eq 0 ] && [ "$out" = "$expected" ]; then
    echo "PASS $name $*"
  else
    echo "FAIL $name $* (status $status)"
    diff <(printf '%s\n' "$expected") <(printf '%s\n' "$out") | sed 's/^/    /'
    fail=1
  fi
}

PE="System.Optional_Pins.Raise_In_Use: optional object is in use"
FB="System.Optional_Pins.Raise_Not_Shared: optional objects used before the tasking run time was loaded"

if [ -z "${FALLBACK:-}" ]; then
  check m1 "main: pinned, pins in use 1
releaser: $PE
main: done"
  check m2 "main: pinned, pins in use 1, pin count 1
main: loaded, pins in use 1, pin count 1
library task: $PE
main: unpinned, pin count 0, object set
main: released"
  check m3 "releaser: $PE
main: done"
  OK4="main: ok, pins in use 0, pin count 0"
  check m4 "$OK4"
  bad=0
  for i in $(seq 1 300); do
    out=$(cd "$W" && timeout 60 ./m5 loop 2>&1)
    if [ "$out" != "$OK4" ]; then
      bad=$((bad + 1))
      [ $bad -eq 1 ] && echo "    m5 run $i: $out"
    fi
  done
  if [ $bad -eq 0 ]; then
    echo "PASS m5 loop (300 runs)"
  else
    echo "FAIL m5 loop ($bad of 300 runs)"
    fail=1
  fi
  SORT=1 check f1 "thread 0: ok
thread 100: ok
thread 1: ok
thread 2: ok
thread 3: ok" main serial
  SORT=1 check f1 "thread 100: ok
thread 1: ok
thread 2: ok
thread 3: ok" nomain serial
  SORT=1 check f1 "thread 0: ok
thread 100: ok
thread 1: ok
thread 2: ok
thread 3: ok" main par
  check f4 "thread 1: ok
thread 2: ok
main: ok FALSE" own
  check f4 "thread 1: PROGRAM_ERROR $PE
thread 2: PROGRAM_ERROR $PE
main: ok FALSE" shared
else
  check m1 "main: pinned, pins in use 1
holder: $FB
releaser: holder did not pin
main: done"
  check m2 "main: pinned, pins in use 1, pin count 1
main: loaded, pins in use 1, pin count 1
library task: $FB
main: unpinned, pin count 0, object set
main: released"
fi

exit $fail
