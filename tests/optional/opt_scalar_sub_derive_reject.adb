--  Derivation from null or S is accepted, with the range and the predicate of
--  S, also in the completion of a private type.

procedure Opt_Scalar_Sub_Derive_Reject is
   type T is range 1 .. 10;
   subtype Ot is null or T;
   subtype Oi is null or Integer;
   type D1 is new Ot;
   type D2 is new Oi;
   type D3 is new D2;
   subtype On is null or Natural;
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;
   subtype Oe is null or Even;
   subtype N5 is null or Integer range 1 .. 5;
   subtype M5 is N5;
   type E1 is new On;
   type E2 is new Oe;
   type E3 is new N5;
   type E4 is new M5;
   package P is
      type Priv is private;
   private
      type Priv is new On;
   end P;
begin
   null;
end Opt_Scalar_Sub_Derive_Reject;

--  TEST: run -gnatX0
