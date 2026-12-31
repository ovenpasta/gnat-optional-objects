--  Pragma External for the type itself: still rejected

procedure Opt_Type_Pragma_Ext_Reject is
   type C is null or range 1 .. 5;
   pragma External (C, C);
   type D is null or range 1 .. 5;
   pragma External (Entity => D, Convention => C);
begin
   null;
end Opt_Type_Pragma_Ext_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_type_pragma_ext_reject.adb:5:24: error: pragma "External" is not yet supported for a type that includes null
--  EXPECT: opt_type_pragma_ext_reject.adb:7:31: error: pragma "External" is not yet supported for a type that includes null
--  ERRORS: 2
