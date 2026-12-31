--  Types declared with a null inclusion: limited views, access types,
--  protected objects, tasks, renamings, aggregates, loops, contracts,
--  conversions between two such types, user-defined operators, overloading.

with Opt_Type_Misc_P, Opt_Type_Misc_Q;
use Opt_Type_Misc_P, Opt_Type_Misc_Q;
with Ada.Text_IO;
use Ada.Text_IO;
procedure Opt_Type_Misc is
   U1 : aliased U := 3; E1 : aliased Opt_Type_Misc_P.E := Bb;
   A : Opt_Type_Misc_P.Acc := U1'Unchecked_Access;
   R : Opt_Type_Misc_P.Rec := (A => U1'Unchecked_Access);
   protected Pr is
      procedure Set (X : T);
      function Get return T;
      entry Wait (X : out T);
   private
      V : T;
      W : E := Aa;
   end Pr;
   protected body Pr is
      procedure Set (X : T) is begin V := X; end Set;
      function Get return T is (V);
      entry Wait (X : out T) when V /= null is
      begin X := V; V := null; end Wait;
   end Pr;
   task Tk is
      entry Go (X : in out T; Y : E := Bb);
   end Tk;
   task body Tk is
   begin
      accept Go (X : in out T; Y : E := Bb) do
         if X = 2 and Y = Bb then X := null; end if;
      end Go;
   end Tk;
   Z : T := 2;
   type Pt is access T;
   P1 : Pt := new T; P2 : Pt := new T'(4);
   Ren : T renames P2.all;
   type Mat is array (1 .. 2, 1 .. 2) of T;
   M : Mat := ((1, null), (null, 4));
   type Rr is record A : T; B : E; end record;
   Q : Rr := (others => <>);
   Vo : T with Volatile;
   function Df (X : T := 3; Y : T := null) return Boolean is (X = 3
     and Y = null)
     with Pre => X /= null, Post => Df'Result or X /= 3;
   procedure Oo (X : out T) is begin X := 1; end Oo;
   C : constant T := (if Z = 2 then 5 else null);
   N : Natural := 0;
begin
   Show (U1'Access); Show2 (U1); Show (E1'Access);
   Show2 (A.all); Show2 (R.A.all);
   Pr.Set (3); Put_Line (Boolean'Image (Pr.Get = 3));
   Pr.Wait (Z); Put_Line (Boolean'Image (Z = 3 and Pr.Get = null));
   Z := 2; Tk.Go (Z); Put_Line (Boolean'Image (Z = null));
   Put_Line (Boolean'Image (P1.all = null and P2.all = 4 and Ren = 4));
   Ren := null; Put_Line (Boolean'Image (P2.all = null));
   for X of M loop if X = null then N := N + 1; end if; end loop;
   Put_Line (N'Image);
   Q := (Q with delta A => 2);
   Put_Line (Boolean'Image (Q = (2, null) and Q /= (null, null)
     and M = Mat'((1, null), (null, 4))));
   Vo := 3; Put_Line (Boolean'Image (Vo = 3));
   Put_Line (Boolean'Image (Df and then not Df (2)));
   Oo (M (1, 2)); Put_Line (Boolean'Image (M (1, 2) = 1 and C = 5));
   declare
      type T2 is null or range 0 .. 100;
      type T3 is null or digits 4;
      A2 : T2 := T2 (M (2, 2)); A3 : T3 := T3 (A2);
      B2 : T2 := T2 (T'(null));
      I : Integer := Integer (A3);
   begin
      Put_Line (Boolean'Image (A2 = 4 and A3 = 4.0 and B2 = null and I = 4));
      A2 := 50; M (1, 1) := T (A2); Put_Line ("bad");
   exception when Constraint_Error => Put_Line ("CE");
   end;
   declare
      type Bl is null or (No, Yes);
      function "+" (L, R : not null Bl) return Bl is (if L = R then
        No else Yes);
      Ov1 : Bl := Yes;
      procedure Ov (X : Bl) is begin Put_Line ("Bl"); end;
      procedure Ov (X : T) is begin Put_Line ("T"); end;
   begin
      Ov (Yes); Ov (3); Ov (Ov1); Ov (T'(null)); Ov (Bl'(null));
      Put_Line (Boolean'Image (Bl'(No) = No));
   end;
end Opt_Type_Misc;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_type_misc_p.ads support/opt_type_misc_p.adb
--  WITH: support/opt_type_misc_q.ads support/opt_type_misc_q.adb
--  OUTPUT: 3
--  OUTPUT: 4
--  OUTPUT: Bb
--  OUTPUT: 4
--  OUTPUT: 4
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  2
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: CE
--  OUTPUT: Bl
--  OUTPUT: T
--  OUTPUT: Bl
--  OUTPUT: T
--  OUTPUT: Bl
--  OUTPUT: TRUE
