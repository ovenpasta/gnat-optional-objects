--  Review 5, F4 (review5/s/i/i3.adb, i4.adb): Ada.Task_Attributes stores a
--  value that fits in an address directly (copying the internal pointer of
--  its optional parts). A type is rejected unless it is known to be larger
--  than an address: by its size when known (representation clause), or by
--  a lower bound of its size (components outside of variant parts).

with Ada.Task_Attributes;

procedure Opt_Nat_Task_Attr_Size is
   type Pay is record V : Integer := 0; end record;

   type E1 is record O : null or Pay; end record;                  -- error
   type E2 is record B : Boolean := False; O : null or Pay; end record;
   type E3 (D : Boolean := False) is record O : null or Pay; end record;
   type E4 is record S : String (1 .. 16); O : null or Pay; end record;
   type E6 is record S : Pay; O : null or Pay; end record;

   type Unit is range 0 .. 0;
   type E7 is record U : Unit := 0; O : null or Pay; end record;   -- error
   for E7 use record
      U at 0 range 0 .. -1;
      O at 0 range 0 .. 63;
   end record;

   package T1 is new Ada.Task_Attributes (E1, (O => null));
   package T2 is new Ada.Task_Attributes (E2, (B => False, O => null));
   package T3 is new Ada.Task_Attributes (E3, (D => False, O => null));
   package T4 is new Ada.Task_Attributes (E4, (S => (others => ' '),
                                                O => null));
   package T6 is new Ada.Task_Attributes (E6, (S => (V => 0), O => null));
   package T7 is new Ada.Task_Attributes (E7, (U => 0, O => null));
begin
   null;
end Opt_Nat_Task_Attr_Size;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_task_attr_size.adb:25:43: error: type "E1" with optional components
--  EXPECT: opt_nat_task_attr_size.adb:31:43: error: type "E7" with optional components
--  ERRORS: 4
