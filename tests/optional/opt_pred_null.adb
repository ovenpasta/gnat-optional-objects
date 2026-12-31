--  Null satisfies the predicates of any subtype that includes it, and their
--  expressions are not evaluated for null (3.2.4(29.2)): in declarations,
--  assignments, parameters, results, components, aggregates, allocators,
--  conversions and membership tests, also for a predicate that comes from a
--  pragma or that mentions null

with Ada.Assertions; use Ada.Assertions;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO;    use Ada.Text_IO;
with Ada.Unchecked_Deallocation;

procedure Opt_Pred_Null is
   Bad   : Natural := 0;
   Tot   : Natural := 0;
   Calls : Natural := 0;

   procedure Check (Id : Integer; OK : Boolean) is
   begin
      Tot := Tot + 1;

      if not OK then
         Bad := Bad + 1;
         Put_Line ("wrong:" & Id'Image);
      end if;
   end Check;

   generic
      with procedure Proc;
   procedure Fails (Id : Integer);

   procedure Fails (Id : Integer) is
   begin
      Proc;
      Check (Id, False);
   exception
      when Assertion_Error => Check (Id, True);
   end Fails;

   function Good (X : Integer) return Boolean;
   function Good (X : Integer) return Boolean is
   begin
      Calls := Calls + 1;
      return X > 0;
   end Good;

   type Small is range -99 .. 99;
   subtype Opt_Int   is null or Integer;
   subtype Opt_Small is null or Small;
   subtype S is Opt_Int with Dynamic_Predicate => Good (S);

   No_I : Opt_Int;

   procedure Contexts is
      type R is record
         C : S;
         D : S := null;
         E : S := No_I;
      end record;
      type A is array (1 .. 2) of S;
      type P is access S;
      procedure Free is new Ada.Unchecked_Deallocation (S, P);

      procedure P_In (X : S := null) is null;

      procedure P_Io (X : in out S) is
      begin
         X := null;
      end P_Io;

      procedure P_Out (X : out S) is
      begin
         X := No_I;
      end P_Out;

      function F return S is (null);

      function G return S is
      begin
         return X : S do
            X := No_I;
         end return;
      end G;

      X1 : S;
      X2 : S := null;
      X3 : constant S := No_I;
      X4 : R;
      X5 : A;
      X6 : P := new S;
      X7 : P := new S'(No_I);
      M  : Opt_Small;
      I  : Opt_Int;
   begin
      X1 := null;
      X1 := No_I;
      X1 := X2;
      X1 := F;
      X1 := G;
      P_In;
      P_In (null);
      P_In (No_I);
      P_Io (X1);
      P_Io (I);
      P_Out (X1);
      P_Out (I);
      X4 := (null, No_I, X3);
      X4.C := null;
      X5 := (null, No_I);
      X5 := (others => No_I);
      X6.all := No_I;
      X7.all := null;
      X1 := S (No_I);
      X1 := S (M);
      X1 := S'(No_I);
      Check (1, No_I in S and then X1 in S and then F in S);
      Check (2, not (No_I not in S));
      Check (3, X1 = null and then X4.C = null and then X5 (2) = null);
      Check (4, Calls = 0);
      Free (X6);
      Free (X7);
   end Contexts;

   --  The value of another optional type

   procedure Values is
      M : Opt_Small := 4;
      X : S;

      procedure R1 is begin X := S (M); end R1;
      procedure R2 is begin X := -1; end R2;
      procedure F1 is new Fails (R1);
      procedure F2 is new Fails (R2);
   begin
      X := S (M);
      Check (11, X = 4 and then Calls > 0);
      M := -1;
      F1 (12);
      F2 (13);
      Check (14, X = 4 and then Opt_Int'(-1) not in S);
   end Values;

   --  Several predicates, a predicate that mentions null, and one that is
   --  True for no null value of its subtype

   procedure Others_Of is
      subtype S2 is S with Predicate => S2 < 9;
      subtype S3 is Opt_Int with Dynamic_Predicate => S3 = null or else S3 > 3;
      subtype S4 is Opt_Int with Dynamic_Predicate => S4 /= null;
      subtype S5 is Opt_Int;
      pragma Predicate (S5, S5 > 3);
      X2 : S2;
      X3 : S3;
      X4 : S4;
      X5 : S5;

      procedure R1 is begin X2 := 9; end R1;
      procedure R2 is begin X2 := -1; end R2;
      procedure R3 is begin X3 := 3; end R3;
      procedure R5 is begin X5 := 3; end R5;
      procedure F1 is new Fails (R1);
      procedure F2 is new Fails (R2);
      procedure F3 is new Fails (R3);
      procedure F5 is new Fails (R5);
   begin
      X2 := null;
      X3 := null;
      X4 := null;
      X5 := null;
      Check (21, X2 in S and then X3 in S3);
      Check (27, X4 in S4 and then X5 in S5);
      F1 (22);
      F2 (23);
      F3 (24);
      F5 (25);
      X2 := 8;
      X3 := 4;
      X4 := 4;
      X5 := 4;
      Check (26, X2 = 8 and then X3 = 4 and then X4 = 4 and then X5 = 4);
   end Others_Of;

   --  Values that are held in a block

   procedure Boxed is
      type Rec is record
         K : Integer;
      end record;
      subtype Opt_Rec is null or Rec;

      package Pk is
         subtype B is Opt_Rec with Dynamic_Predicate => Good (B.K);
      end Pk;
      use Pk;

      type R is record
         C : B;
      end record;

      N : Opt_Rec;
      X : B;
      Y : R;
      Z : array (1 .. 2) of B;

      procedure R1 is begin X := (K => -1); end R1;
      procedure F1 is new Fails (R1);
   begin
      Calls := 0;
      X := null;
      X := N;
      Y.C := N;
      Y := (C => null);
      Z := (others => N);
      Check (31, N in B and then Calls = 0);
      X := (K => 1);
      Check (32, X.K = 1 and then Calls > 0);
      F1 (33);
      Check (34, X.K = 1);
   end Boxed;

   --  Predicate_Failure is evaluated for a value only, which it can use

   procedure Messages is
      Pe : exception;

      type Rec is record
         K : Integer;
      end record;
      subtype Opt_Rec is null or Rec;
      subtype Opt_Str is null or String;

      function Im (X : Integer) return String is (X'Image);

      subtype M1 is Opt_Int with
        Dynamic_Predicate => M1 > 0,
        Predicate_Failure => raise Pe with "v" & Im (M1);
      subtype M2 is Opt_Rec with
        Dynamic_Predicate => M2.K > 0,
        Predicate_Failure => M2.K'Image & Im (M2.K);
      subtype M3 is Opt_Str with
        Dynamic_Predicate => M3'Length > 2,
        Predicate_Failure => M3 & M3'Length'Image;

      X1 : M1;
      X2 : M2;
      X3 : M3;

      function Message (Id : Integer) return String is
      begin
         case Id is
            when 1      => X1 := -3;
            when 2      => X2 := (K => -4);
            when others => X3 := "ab";
         end case;

         return "none";
      exception
         when E : Pe | Assertion_Error => return Exception_Message (E);
      end Message;

      --  Conditional messages, with a function whose body comes later

      package Pk is
         function Msg (X : Integer) return String;

         subtype C1 is Opt_Int with
           Dynamic_Predicate => C1 > 0,
           Predicate_Failure =>
             (if Integer'(C1) = -1 then "one" else Msg (C1));
         subtype C2 is Opt_Int with
           Dynamic_Predicate => C2 > 0,
           Predicate_Failure =>
             (if C2 < -1 then "low" else Integer'Image (C2) & Msg (3));
         subtype C3 is Opt_Int with
           Dynamic_Predicate => C3 > 0,
           Predicate_Failure =>
             (case Integer'(C3) is when -1     => "one",
                                   when others => Msg (C3 + 1));
      end Pk;

      package body Pk is
         function Msg (X : Integer) return String is ("m" & X'Image);
      end Pk;

      Y1 : Pk.C1;
      Y2 : Pk.C2;
      Y3 : Pk.C3;

      function Conditional (Id : Integer; V : Integer) return String is
      begin
         case Id is
            when 1      => Y1 := V;
            when 2      => Y2 := V;
            when others => Y3 := V;
         end case;

         return "none";
      exception
         when E : Assertion_Error => return Exception_Message (E);
      end Conditional;

   begin
      X1 := null;
      X2 := null;
      X3 := null;
      Check (41, Message (1) = "v-3");
      Check (42, Message (2) = "-4-4");
      Check (43, Message (3) = "ab 2");
      Check (44, X1 = null and then X2 = null and then X3 = null);
      Check (45, Opt_Int'(-1) not in M1);
      Check (46, Conditional (1, -1) = "one");
      Check (47, Conditional (1, -5) = "m-5");
      Check (48, Conditional (2, -1) = "-1m 3");
      Check (49, Conditional (2, -5) = "low");
      Check (50, Conditional (3, -1) = "one");
      Check (51, Conditional (3, -5) = "m-4");
      Check (52, Conditional (3, 5) = "none" and then Y3 = 5);
      Check (53, Y1 = null and then Y2 = null);
   end Messages;

begin
   Contexts;
   Values;
   Others_Of;
   Boxed;
   Messages;
   Put_Line (Bad'Image & " of" & Tot'Image);
end Opt_Pred_Null;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  0 of 32
--  VALGRIND
--  TEST: run -gnatX0 -gnata -O2
--  OUTPUT:  0 of 32
