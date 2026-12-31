--  Conversions of optional scalars that are illegal, or view conversions that
--  are not supported: all are rejected

procedure Opt_Scalar_Conv_Reject is
   subtype OI is null or Integer;
   subtype OF1 is null or Float;
   type T is new Integer range 0 .. 9;
   type Tw is new Integer;
   subtype OT is null or T;
   subtype Otw is null or Tw;
   type E1 is (A, B);
   subtype OE is null or E1;
   type D1 is new OI;
   type R is record I : Integer; end record;
   type R2 is new R;
   subtype OR1 is null or R;
   subtype OR2 is null or R2;
   X : OI := 3; F : OF1; Y : OT; D : D1; E : OE; Bx : OR1; Bx2 : OR2; I : Integer := 1; Fl : Float := 1.0; Tws : Otw;
   procedure Of_Out (Z : out OF1) is begin Z := null; end Of_Out;
   procedure Of_Io (Z : in out OF1) is begin Z := null; end Of_Io;
   procedure Ot_Out (Z : out OT) is begin Z := null; end Ot_Out;
   procedure Oi_Out (Z : out OI) is begin Z := null; end Oi_Out;
   procedure Sc_Io (Z : in out Float) is begin Z := 1.0; end Sc_Io;
   procedure Al (Z : aliased in out OF1) is begin Z := null; end Al;
   function G return OI is (3);
   function G return OF1 is (3.0);
   function H return Integer is (3);
   function H return OF1 is (3.0);
   protected Pr is entry En (Z : in out OF1); procedure Pp (Z : in out OF1); end Pr;
   protected body Pr is
     entry En (Z : in out OF1) when True is begin Z := null; end En;
     procedure Pp (Z : in out OF1) is begin Z := null; end Pp;
   end Pr;
   Rn : OF1 renames OF1 (X);
begin
   Of_Out (OF1 (X));
   Ot_Out (OT (X));
   Oi_Out (OI (Y));
   Oi_Out (OI (Tws));
   Of_Io (OF1 (OT (X)));
   Of_Io (OF1 (I));
   Of_Io (OF1 (Fl));
   Sc_Io (Float (OT (X)));
   Sc_Io (OF1 (X));
   Al (OF1 (X));
   Pr.En (OF1 (X));
   Pr.Pp (OF1 (X));
   select Pr.En (OF1 (X)); else null; end select;
   OF1 (X) := F;
   F := OF1 (True);
   F := OF1 (E);
   E := OE (X);
   I := Integer (E);
   I := Integer (D);
   F := OF1 (D);
   X := OI (null);
   X := OI ("abc");
   F := OF1 (Bx);
   F := OF1 (G);
   I := Integer (G);
   I := Integer (H);
   F := OF1 (H);
   Bx2 := OR2 (Bx);
   Bx2 := OR2 (R'(I => 1));
   X := OI'(Y);
   D := D1 (I);
   Of_Io (OF1 (OI (X)));
   F := OF1 (B);
end Opt_Scalar_Conv_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_scalar_conv_reject.adb:36:12: error: view conversion to type "OF1" defined at line 6 is not yet supported for an out parameter: the types are not derived from the same type
--  EXPECT: opt_scalar_conv_reject.adb:37:12: error: view conversion to type "OT" defined at line 9 is not supported for an out parameter: its initial value could be out of range
--  EXPECT: opt_scalar_conv_reject.adb:40:11: error: nested view conversion to type "OF1" defined at line 6 is not yet supported
--  EXPECT: opt_scalar_conv_reject.adb:41:11: error: view conversion of a scalar object to type "OF1" defined at line 6 is not yet supported
--  EXPECT: opt_scalar_conv_reject.adb:42:11: error: view conversion of a scalar object to type "OF1" defined at line 6 is not yet supported
--  EXPECT: opt_scalar_conv_reject.adb:43:18: error: nested view conversion to type "OT" defined at line 9 is not yet supported
--  EXPECT: opt_scalar_conv_reject.adb:44:11: error: view conversion to type "OF1" defined at line 6 cannot be an actual for a formal whose type excludes null
--  EXPECT: opt_scalar_conv_reject.adb:45:08: error: view conversion to type "OF1" defined at line 6 is not supported for a parameter that is passed by reference
--  EXPECT: opt_scalar_conv_reject.adb:46:11: error: view conversion to type "OF1" defined at line 6 is not yet supported in an entry call
--  EXPECT: opt_scalar_conv_reject.adb:48:18: error: view conversion to type "OF1" defined at line 6 is not yet supported in an entry call
--  EXPECT: opt_scalar_conv_reject.adb:49:04: error: left hand side of assignment must be a variable
--  EXPECT: opt_scalar_conv_reject.adb:50:14: error: illegal operand for numeric conversion
--  EXPECT: opt_scalar_conv_reject.adb:51:09: error: illegal operand for conversion to type "OF1" defined at line 6
--  EXPECT: opt_scalar_conv_reject.adb:52:09: error: illegal operand for conversion to type "OE" defined at line 12
--  EXPECT: opt_scalar_conv_reject.adb:53:18: error: illegal operand for numeric conversion
--  EXPECT: opt_scalar_conv_reject.adb:56:09: error: argument of conversion cannot be null
--  EXPECT: opt_scalar_conv_reject.adb:56:09: error: use qualified expression instead
--  EXPECT: opt_scalar_conv_reject.adb:57:09: error: argument of conversion cannot be string literal
--  EXPECT: opt_scalar_conv_reject.adb:57:09: error: use qualified expression instead
--  EXPECT: opt_scalar_conv_reject.adb:58:09: error: invalid conversion, not compatible with type "OR1" defined at line 16
--  EXPECT: opt_scalar_conv_reject.adb:59:14: error: ambiguous operand in conversion
--  EXPECT: opt_scalar_conv_reject.adb:59:14: error: possible interpretation at line 25
--  EXPECT: opt_scalar_conv_reject.adb:59:14: error: possible interpretation at line 26
--  EXPECT: opt_scalar_conv_reject.adb:60:18: error: ambiguous operand in conversion
--  EXPECT: opt_scalar_conv_reject.adb:60:18: error: possible interpretation at line 25
--  EXPECT: opt_scalar_conv_reject.adb:60:18: error: possible interpretation at line 26
--  EXPECT: opt_scalar_conv_reject.adb:61:18: error: ambiguous operand in conversion
--  EXPECT: opt_scalar_conv_reject.adb:61:18: error: possible interpretation at line 27
--  EXPECT: opt_scalar_conv_reject.adb:61:18: error: possible interpretation at line 28
--  EXPECT: opt_scalar_conv_reject.adb:62:14: error: ambiguous operand in conversion
--  EXPECT: opt_scalar_conv_reject.adb:62:14: error: possible interpretation at line 27
--  EXPECT: opt_scalar_conv_reject.adb:62:14: error: possible interpretation at line 28
--  EXPECT: opt_scalar_conv_reject.adb:63:11: error: invalid conversion, not compatible with type "OR1" defined at line 16
--  EXPECT: opt_scalar_conv_reject.adb:64:11: error: invalid conversion, not compatible with type "R" defined at line 14
--  EXPECT: opt_scalar_conv_reject.adb:65:13: error: expected type "OI" defined at line 5
--  EXPECT: opt_scalar_conv_reject.adb:65:13: error: found type null or "T" defined at line 7
--  EXPECT: opt_scalar_conv_reject.adb:67:11: error: nested view conversion to type "OF1" defined at line 6 is not yet supported
--  EXPECT: opt_scalar_conv_reject.adb:68:14: error: illegal operand for numeric conversion
--  ERRORS: 38
