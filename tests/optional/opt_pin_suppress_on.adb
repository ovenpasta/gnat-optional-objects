--  Interference check (review6/s/d2, item 10): the check is suppressed for
--  regions of code (and the optional types declared there), not for an
--  entity: pragma Suppress (Interference_Check, On => X) was accepted and
--  silently ignored; it is rejected. Without On, it applies.

procedure Opt_Pin_Suppress_On is
   type Arr is array (1 .. 64) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   X : null or Rec;
   procedure Kill (A : in out Arr) is
   begin
      X := null;
   end Kill;
   procedure T1 is
      pragma Suppress (Interference_Check);
   begin
      Kill (X.A);
   end T1;
   procedure T2 is
      pragma Suppress (Interference_Check, On => X);
   begin
      Kill (X.A);
   end T2;
   procedure T3 is
      pragma Unsuppress (Interference_Check, On => X);
   begin
      Kill (X.A);
   end T3;
begin
   null;
end Opt_Pin_Suppress_On;

--  TEST: error -gnatX0
--  ERRORS: 2
--  EXPECT: opt_pin_suppress_on.adb:22:50: error: pragma "Suppress" cannot apply to an entity for Interference_Check
--  EXPECT: opt_pin_suppress_on.adb:27:52: error: pragma "Unsuppress" cannot apply to an entity for Interference_Check
