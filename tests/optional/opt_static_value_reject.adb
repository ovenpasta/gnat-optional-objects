--  A conversion of a scalar optional is not a static expression: it cannot be
--  used where one is required

procedure Opt_Static_Value_Reject is
   subtype Opt_Int is null or Integer;
   subtype Opt_Flt is null or Float;
   type T is range 1 .. Integer (Opt_Int'(3));
   N : constant := Integer (Opt_Int'(3));
   M : constant := Integer (Opt_Flt'(3.0));
   X : Integer := 1;
begin
   case X is
      when Integer (Opt_Int'(3)) => null;
      when others => null;
   end case;
end Opt_Static_Value_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_static_value_reject.adb:7:25: error: non-static expression used for integer type bound
--  EXPECT: opt_static_value_reject.adb:7:41: error: selected component is never static (RM 4.9)
--  EXPECT: opt_static_value_reject.adb:8:20: error: non-static expression used in number declaration
--  EXPECT: opt_static_value_reject.adb:8:36: error: selected component is never static (RM 4.9)
--  EXPECT: opt_static_value_reject.adb:9:20: error: non-static expression used in number declaration
--  EXPECT: opt_static_value_reject.adb:9:36: error: selected component is never static (RM 4.9)
--  EXPECT: opt_static_value_reject.adb:13:12: error: choice given in case statement is not static
--  EXPECT: opt_static_value_reject.adb:13:28: error: selected component is never static (RM 4.9)
--  ERRORS: 8
