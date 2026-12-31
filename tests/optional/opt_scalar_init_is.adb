pragma Initialize_Scalars;

--  The default initialization and the aggregates of scalar optionals leave
--  the value component of a null one unset or invalid, without raising (with
--  Default_Value, Initialize_Scalars, validity checks); the reads of the
--  value and the in out actuals are checked

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Scalar_Init_P; use Opt_Scalar_Init_P;
procedure Opt_Scalar_Init_Is is
   procedure Say (S : String; B : Boolean) is
   begin
      Put_Line (S & " " & B'Image);
   end Say;
   procedure Read (S : String; V : in out P) is
   begin
      Put_Line (S & " BAD" & V'Image);
   end Read;
   X : null or T;
   Y : null or D := null;
   K : constant null or P := null;
   V : A;
   V2 : A := (others => null);
   V3 : A := (1 => 2, others => <>);
   Q : R;
   Q2 : R := (X => null, Y => null, Z => null, W => null, B => null);
   Q3 : R := (others => <>);
   type RP is access R;
   type PP is access N;
   type AP is access A;
   H : RP := new R;
   H2 : RP := new R'(Q2);
   H3 : PP := new N;
   H4 : AP := new A;
   H5 : AP := new A'(others => null);
   I : P := 1;
begin
   Say ("decl", X = null and then Y = null and then K = null);
   Say ("arr", V (2) = null and then V2 (3) = null and then V3 (2) = null);
   Say ("rec", Q.X = null and then Q.Y = null and then Q.Z = 5
               and then Q.W = null and then Q.B = null);
   Say ("rec agg", Q2.X = null and then Q3.Z = 5 and then Q3.X = null);
   Say ("alloc", H.X = null and then H2.Z = null and then H3.all = null
                 and then H4 (1) = null and then H5 (2) = null);
   Say ("ext", Make (0).W = null and then Make (3).W = 3);
   Say ("lib", G = null and then GR.Y = null and then GA (1) = null);
   X := null;
   Q := (X => null, Y => null, Z => null, W => null, B => null);
   V := (others => null);
   V (1 .. 2) := V (2 .. 3);
   Say ("assign", X = null and then Q = Q2 and then V = V2
                  and then V /= V3 and then Q /= Q3);
   begin
      Read ("x", V (1));
   exception
      when Constraint_Error => Put_Line ("CE elem");
   end;
   begin
      Read ("q", Q.W);
   exception
      when Constraint_Error => Put_Line ("CE comp");
   end;
   begin
      Read ("h", H4 (1));
   exception
      when Constraint_Error => Put_Line ("CE heap");
   end;
   begin
      I := K;
      Put_Line ("BAD" & I'Image);
   exception
      when Constraint_Error => Put_Line ("CE read");
   end;
   begin
      I := (if I = 1 then Q.Z else 2);
      Put_Line ("BAD");
   exception
      when Constraint_Error => Put_Line ("CE ifexpr");
   end;
end Opt_Scalar_Init_Is;

--  TEST: run -gnatX0 -gnatec=opt_scalar_init.adc
--  WITH: support/opt_scalar_init_p.ads support/opt_scalar_init_p.adb support/opt_scalar_init.adc
--  VALGRIND-ACCESS
--  OUTPUT: decl TRUE
--  OUTPUT: arr TRUE
--  OUTPUT: rec TRUE
--  OUTPUT: rec agg TRUE
--  OUTPUT: alloc TRUE
--  OUTPUT: ext TRUE
--  OUTPUT: lib TRUE
--  OUTPUT: assign TRUE
--  OUTPUT: CE elem
--  OUTPUT: CE comp
--  OUTPUT: CE heap
--  OUTPUT: CE read
--  OUTPUT: CE ifexpr
--  TEST: run -gnatX0 -gnatec=opt_scalar_init.adc -gnatVa
--  WITH: support/opt_scalar_init_p.ads support/opt_scalar_init_p.adb support/opt_scalar_init.adc
--  VALGRIND-ACCESS
--  OUTPUT: decl TRUE
--  OUTPUT: arr TRUE
--  OUTPUT: rec TRUE
--  OUTPUT: rec agg TRUE
--  OUTPUT: alloc TRUE
--  OUTPUT: ext TRUE
--  OUTPUT: lib TRUE
--  OUTPUT: assign TRUE
--  OUTPUT: CE elem
--  OUTPUT: CE comp
--  OUTPUT: CE heap
--  OUTPUT: CE read
--  OUTPUT: CE ifexpr
--  TEST: run -gnatX0 -gnatec=opt_scalar_init.adc -gnatVa -O2 -gnata
--  WITH: support/opt_scalar_init_p.ads support/opt_scalar_init_p.adb support/opt_scalar_init.adc
--  VALGRIND-ACCESS
--  OUTPUT: decl TRUE
--  OUTPUT: arr TRUE
--  OUTPUT: rec TRUE
--  OUTPUT: rec agg TRUE
--  OUTPUT: alloc TRUE
--  OUTPUT: ext TRUE
--  OUTPUT: lib TRUE
--  OUTPUT: assign TRUE
--  OUTPUT: CE elem
--  OUTPUT: CE comp
--  OUTPUT: CE heap
--  OUTPUT: CE read
--  OUTPUT: CE ifexpr
