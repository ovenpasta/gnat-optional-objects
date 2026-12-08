--  Step 3.4: the equality of an optional object and of a value is only
--  available where it would be for two values of the designated type (the
--  operators of the type are visible), and only with a value of that type

with Opt_Other;

procedure Opt_Mixed_Reject is
   type Rec is record
      I : Integer;
   end record;
   type Other is record
      I : Integer;
   end record;

   X : null or Opt_Other.R;
   V : Opt_Other.R := (I => 1);
   Y : null or Rec;
   O : Other := (I => 1);
   B : Boolean;
begin
   B := X = V;
   B := Y = O;
   B := O /= Y;
   B := Y = 1;
end Opt_Mixed_Reject;

--  TEST: error -gnatX0
--  WITH: support/opt_other.ads
--  EXPECT: opt_mixed_reject.adb:21:11: error: operator for type "R" defined at opt_other.ads:4 is not directly visible
--  EXPECT: opt_mixed_reject.adb:22:11: error: invalid operand types for operator "="
--  EXPECT: opt_mixed_reject.adb:23:11: error: invalid operand types for operator "/="
--  EXPECT: opt_mixed_reject.adb:24:11: error: invalid operand types for operator "="
