--  Attribute Move (AI22-0164-3) is a GNAT extension that needs -gnatX0
--  (even where no null inclusion is used)

procedure Opt_Move_Gate is
   type Arr is array (1 .. 3) of Integer;
   S, T : Arr := (others => 0);
begin
   T := S'Move;
end Opt_Move_Gate;

--  TEST: error
--  ERRORS: 2
--  EXPECT: opt_move_gate.adb:8:10: error: attribute "Move" is a GNAT-specific extension
--  TEST: error -gnatX
--  ERRORS: 2
--  EXPECT: opt_move_gate.adb:8:10: error: attribute "Move" is a GNAT-specific extension
--  TEST: error -gnatX0
--  ERRORS: 1
--  EXPECT: opt_move_gate.adb:8:10: error: attribute "Move" of an object that is not optional is not yet supported
