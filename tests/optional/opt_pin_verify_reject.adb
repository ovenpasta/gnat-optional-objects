--  Interference check (pins), review7 A3/A7 and item 0 (fail closed): the
--  triggering statement of an asynchronous select cannot be wrapped in a
--  region (it must remain an entry call); a dereference in its actuals,
--  which a call that may execute user code (the entry call) can use, is
--  rejected by the verifier. With the check suppressed, the program is
--  accepted (and erroneous if the entry releases the optional object).

procedure Opt_Pin_Verify_Reject is
   type Rec is record
      S : String (1 .. 4) := "abcd";
   end record;
   X : null or Rec := (S => "abcd");

   protected P is
      entry E (S : in out String);
   end P;
   protected body P is
      entry E (S : in out String) when True is
      begin
         null;
      end E;
   end P;
begin
   select
      P.E (X.S);
   then abort
      null;
   end select;
end Opt_Pin_Verify_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_pin_verify_reject.adb:25:12: error: optional object used in a construct where interference cannot be checked (not yet supported)
--  EXPECT: opt_pin_verify_reject.adb:25:12: error: code called at line 25 may release or replace the object while the reference is in use
--  EXPECT: opt_pin_verify_reject.adb:25:12: error: possible fix: copy the value into a constant declared before the statement
--  ERRORS: 3

--  TEST: compile -gnatX0 -gnatp
