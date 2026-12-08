--  Phase 2.1: optional objects whose types are declared in a library
--  package body (support/opt_body_types.adb)

with Opt_Body_Types;

procedure Opt_Run_Body is
begin
   Opt_Body_Types.Run;
end Opt_Run_Body;

--  TEST: run -gnatX0
--  WITH: support/opt_payload.ads support/opt_payload.adb support/opt_body_types.ads support/opt_body_types.adb
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   built 3 nodes
--  OUTPUT: ok   initialization copies 3 nodes
--  OUTPUT: ok   initialization copy is deep
--  OUTPUT: ok   assignment copy is deep
--  OUTPUT: ok   payloads after two copies: 9
--  OUTPUT: ok   copies released at scope exit: 3
--  OUTPUT: ok   subtree released
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   self assignment
--  OUTPUT: ok   all released at scope exit: 0
--  OUTPUT: ok   released on exception: 0
--  OUTPUT: ok   record copy is deep
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   payloads in records and arrays: 8
--  OUTPUT: ok   records and arrays released: 0
--  OUTPUT: ok   mutual recursion: deep copy
--  OUTPUT: ok   record type frozen after its null inclusion: deep copy
--  OUTPUT: ok   optional unconstrained array: deep copy
--  OUTPUT: ok   optional unconstrained array: bounds copied
--  OUTPUT: ok   library-level object
