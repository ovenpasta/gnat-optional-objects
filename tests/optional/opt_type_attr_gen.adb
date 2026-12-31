--  Attributes of optional scalar types in generic units, in contracts, and
--  in expressions that are evaluated conditionally

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Type_Attr_P;
with Opt_Type_Attr_G;
procedure Opt_Type_Attr_Gen is
   package G1 is new Opt_Type_Attr_G (Integer, 4);
   package G2 is new Opt_Type_Attr_G (Opt_Type_Attr_P.I, 6);

   type T is null or range 0 .. 20;
   subtype Even is T
     with Dynamic_Predicate => Even = null or else T'Pos (Even) mod 2 = 0;
   subtype Bounds is T range T'First + 1 .. T'Pred (T'Last);

   function Half (X : T) return T is
     (if X = null then null else T'Val (T'Pos (X) / 2))
     with Post => Half'Result = null or else T'Max (Half'Result, X) = X;

   function Parse (S : String) return T is
     (if S'Length > 0 and then T'Value (S) = null then 0
      elsif S'Length > 0 then T'Value (S) else null);

   E : Even := 4;
   X : T;
begin
   G1.Show (7);
   G1.Show (null, G1.C'First, 5, " 4");
   G2.Show (G2.Next (8));
   Put_Line (Integer'Image (G1.K1) & G1.K2'Image & G1.K3'Image & G2.K3'Image
     & G1.B1'Image & Opt_Type_Attr_P.I'Image (G1.Next (3)));
   Put_Line (T'Image (Half (9)) & T'Image (Half (null))
     & T'Image (Bounds'First) & T'Image (Bounds'Last));
   Put_Line (T'Image (Parse ("")) & T'Image (Parse ("null"))
     & T'Image (Parse ("7")));
   begin
      E := T'Succ (E);
      Put_Line ("no predicate check");
   exception
      when others => Put_Line ("predicate" & T'Image (E));
   end;
   begin
      X := T'Val (G1.U'Pos (G1.Next (null)));
      Put_Line ("no null check" & T'Image (X));
   exception
      when Constraint_Error => Put_Line ("CE");
   end;
end Opt_Type_Attr_Gen;

--  TEST: run -gnatX0 -gnata -gnatws
--  WITH: support/opt_type_attr_p.ads
--  WITH: support/opt_type_attr_g.ads support/opt_type_attr_g.adb
--  OUTPUT:  7BLUENULLNULL 3 42
--  OUTPUT: null operand
--  OUTPUT: NULLRED 5 4 3 42
--  OUTPUT:  4
--  OUTPUT:  9BLUENULLNULL 3 42
--  OUTPUT: null operand
--  OUTPUT:  100 11 51 51TRUE 4
--  OUTPUT:  4NULL 1 19
--  OUTPUT: NULL 0 7
--  OUTPUT: predicate 4
--  OUTPUT: CE
