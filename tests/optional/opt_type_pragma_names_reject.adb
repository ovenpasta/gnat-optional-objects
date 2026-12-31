--  The pragmas that apply to the type itself are still rejected, also if the
--  type has the name of a convention or a check.

procedure Opt_Type_Pragma_Names_Reject is
   type C is null or range 1 .. 5;
   pragma Convention (C, C);
   type D is null or range 1 .. 5;
   pragma Convention (Entity => D, Convention => C);
   type Range_Check is null or range 1 .. 5;
   pragma Suppress (Range_Check, Range_Check);
   type E is null or range 1 .. 5;
   pragma Atomic (E);
   type F is null or range 1 .. 5;
   pragma Volatile (F);
begin
   null;
end Opt_Type_Pragma_Names_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_type_pragma_names_reject.adb:6:26: error: pragma "Convention" is not yet supported for a type that includes null
--  EXPECT: opt_type_pragma_names_reject.adb:8:33: error: pragma "Convention" is not yet supported for a type that includes null
--  EXPECT: opt_type_pragma_names_reject.adb:10:34: error: pragma "Suppress" is not yet supported for a type that includes null
--  EXPECT: opt_type_pragma_names_reject.adb:12:19: error: pragma "Atomic" is not yet supported for a type that includes null
--  EXPECT: opt_type_pragma_names_reject.adb:14:21: error: pragma "Volatile" is not yet supported for a type that includes null
--  ERRORS: 5
