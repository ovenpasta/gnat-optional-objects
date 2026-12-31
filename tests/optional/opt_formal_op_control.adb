--  A call of a subprogram of the ancestor of a formal derived type, with null
--  removed (see opt_formal_op), whose result has controlled parts: it is
--  converted, and must be adjusted when it is copied, unlike that of a call.
--  Each value is finalized once.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_formal_ctrl_p.ads support/opt_formal_ctrl_p.adb
--  VALGRIND
--  OUTPUT: done

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_formal_ctrl_p.ads support/opt_formal_ctrl_p.adb
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Formal_Ctrl_P; use Opt_Formal_Ctrl_P;
procedure Opt_Formal_Op_Control is
   package P renames Opt_Formal_Ctrl_P;

   --  In all the contexts, a value is 6 = X + X = F (X) = Y - X

   generic
      type T is new R;
      type U is new R;
   package G is
      procedure Test (X, Y : T; Z : U; Name : String);
   end G;

   package body G is
      type A is array (1 .. 2) of T;
      type B is array (1 .. 2) of A;
      type Rec is record
         I : Integer;
         Q : T;
         V : A;
      end record;

      procedure Check (Name : String; X : T) is
      begin
         if X.X /= 6 or else X.H.P.all /= 6 then
            Put_Line ("FAILED " & Name);
         end if;
      end Check;

      procedure Objects (X, Y : T) is
         Z1 : T := X + X;
         Z2 : constant T := F (X);
         Z3 : T := Y - X;
      begin
         Check ("object +", Z1);
         Check ("object F", Z2);
         Check ("object -", Z3);
         Z1 := F (X);
         Z3 := X + X;
         Check ("assignment F", Z1);
         Check ("assignment +", Z3);
         Z3 := Y - X;
         Check ("assignment -", Z3);
         Z3 := Z3 + X - X;
         Check ("nested", Z3);
      end Objects;

      procedure Aggregates (X, Y : T) is
         A1 : A := (others => X + X);
         A2 : A := (others => F (X));
         A3 : A := (others => Y - X);
         A4 : A := (X + X, F (X));
         B1 : B := (others => (others => X + X));
         R1 : Rec := (1, X + X, (others => Y - X));
         R2 : constant Rec := (R1 with delta Q => F (X));
         A5 : constant A := (A1 with delta 2 => X + X);
         A6 : constant A := (for I in 1 .. 2 => X + X);
      begin
         for J in 1 .. 2 loop
            Check ("others +", A1 (J));
            Check ("others F", A2 (J));
            Check ("others -", A3 (J));
            Check ("positional", A4 (J));
            Check ("two dimensions", B1 (J) (3 - J));
            Check ("array in record", R1.V (J));
            Check ("array delta", A5 (J));
            Check ("iterated", A6 (J));
         end loop;

         Check ("record", R1.Q);
         Check ("record delta", R2.Q);
         A1 := (others => F (X));
         B1 := (others => (X + X, Y - X));
         R1 := (2, F (X), (F (X), X + X));
         Check ("assigned others", A1 (2));
         Check ("assigned two dimensions", B1 (2) (2));
         Check ("assigned record", R1.V (1));
      end Aggregates;

      procedure Others_Contexts (X, Y : T; I : Integer) is
         type Def is record
            Q : T := T (P.Make (1)) + T (P.Make (5));
         end record;
         type Def_Array is array (1 .. 2) of Def;

         function Ret_1 return T is (X + X);
         function Ret_2 return A is (others => X + X);

         function Ret_3 return T is
         begin
            return Z : T := F (X) do
               Z.X := 6;
            end return;
         end Ret_3;

         function Ret_4 return T is
         begin
            return (if I = 1 then X + X else Y - X);
         end Ret_4;

         procedure Defaults (Z : T := X + X; W : T := Y - X) is
         begin
            Check ("default +", Z);
            Check ("default -", W);
         end Defaults;

         D : Def_Array;
         E : Def_Array := (others => <>);
         C1 : T := (if I = 1 then X + X else X);
         C2 : A := (others => (if I = 2 then X else F (X)));
         C3 : T := (declare Q : constant T := X + X; begin Q + X - X);
      begin
         Check ("component default", D (2).Q);
         Check ("component default <>", E (2).Q);
         Check ("if", C1);
         Check ("if in aggregate", C2 (1));
         Check ("declare", C3);
         Check ("return +", Ret_1);
         Check ("return aggregate", Ret_2 (2));
         Check ("extended return", Ret_3);
         Check ("return if", Ret_4);
         Check ("actual", X + X);
         Check ("qualified", T'(Y - X));
         Defaults;
         Defaults (X + X);

         declare
            type Ptr is access T;
            type Ptr_A is access A;
            for Ptr'Storage_Size use 1000;
            for Ptr_A'Storage_Size use 1000;
            P1 : Ptr := new T'(X + X);
            P2 : Ptr := new T'(Y - X);
            P3 : Ptr_A := new A'(others => X + X);
         begin
            Check ("allocator +", P1.all);
            Check ("allocator -", P2.all);
            Check ("allocator aggregate", P3 (2));
         end;
      end Others_Contexts;

      procedure Test (X, Y : T; Z : U; Name : String) is
         N : constant Integer := Live;
      begin
         Objects (X, Y);

         if Live /= N then
            Put_Line ("FAILED objects " & Name & Integer'Image (Live - N));
         end if;

         Aggregates (X, Y);

         if Live /= N then
            Put_Line ("FAILED aggregates " & Name & Integer'Image (Live - N));
         end if;

         Others_Contexts (X, Y, 1);

         if Live /= N then
            Put_Line ("FAILED others " & Name & Integer'Image (Live - N));
         end if;

         --  Two formal types whose actual may be the same

         declare
            V : U := Z - Z;
         begin
            V := Z + Z;

            if V.X /= 6 then
               Put_Line ("FAILED second formal type " & Name);
            end if;
         end;
      end Test;
   end G;

   type D is new R;
   type D2 is new D;
   package G1 is new G (R, R);
   package G2 is new G (D, D);
   package G3 is new G (D2, D);
begin
   G1.Test (P.Make (3), P.Make (9), P.Make (3), "R");
   G2.Test (D (P.Make (3)), D (P.Make (9)), D (P.Make (3)), "D");
   G3.Test (D2 (P.Make (3)), D2 (P.Make (9)), D (P.Make (3)), "D2");

   if Live /= 0 then
      Put_Line ("FAILED live" & Live'Image);
   end if;

   Put_Line ("done");
end Opt_Formal_Op_Control;
