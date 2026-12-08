--  Interference check (pins), review4/s/k01.adb (W3): the known gap of the
--  capture of the source (target with side effects, discriminant-dependent
--  component, others aggregate with a releasing call) is now detected: the
--  bounds read before the calls are a fact pinned until the assignment.

--  The admitted KNOWN GAP: target with side effects, discriminant-dependent
--  array component, others aggregate with a releasing call.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions;
procedure Opt_Pin_Aggregate_Target is
   type Vec is array (Positive range <>) of Integer;
   type T (L : Natural := 0) is record V : Vec (1 .. L); end record;
   type Cell is record O : null or T; end record;
   type Arr is array (1 .. 3) of Cell;
   Y : Arr;
   Calls : Natural := 0;
   function F return Positive is begin Calls := Calls + 1; return 2; end F;
   function Nuke return Integer is begin Y (2).O := null; return 7; end Nuke;
   function Repl return Integer is begin Y (2).O := T'(L => 1, V => (1 => 0)); return 7; end Repl;
begin
   for K in 1 .. 2 loop
      Y := (others => (O => T'(L => 64, V => (others => 1))));
      begin
         case K is
            when 1 => Y (F).O.V := (others => Nuke);
            when others => Y (F).O.V := (others => Repl);
         end case;
         Put_Line (K'Image & " done");
      exception
         when E : others => Put_Line (K'Image & " " & Ada.Exceptions.Exception_Information (E));
      end;
   end loop;
   Y := (others => (O => null));
end Opt_Pin_Aggregate_Target;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  2 raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  2 raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
