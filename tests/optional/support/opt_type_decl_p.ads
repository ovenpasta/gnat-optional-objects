--  Package of opt_type_decl.adb: types declared with a null inclusion

package Opt_Type_Decl_P is
   type Rating is null or range 1 .. 5;
   type Color is null or (Low, Mid, High);
   type Byte is null or mod 256;
   type Flt is null or digits 6 range -10.0 .. 10.0;
   type Fix is null or delta 0.125 range 0.0 .. 100.0;
   type Dec is null or delta 0.01 digits 8;
   subtype Good is Rating range 3 .. 5;
   subtype Same is Rating;
   subtype Val is not null Rating;
   subtype Top is not null Rating range 4 .. 5;
   type Rec is record
      R : Rating;
      C : Color := High;
      D : Dec := 1.25;
   end record;
   type Arr is array (Positive range <>) of Rating;
   function Pass (X : Rating) return Rating is (X);
   procedure Set (X : in out Rating; Y : out Color; V : Rating);
   Def : constant Rating;
   Obj : Rating;
private
   type Hid is null or range 0 .. 7;
   H : Hid := 3;
   Def : constant Rating := 2;
end Opt_Type_Decl_P;
