--  Formal types derived from a formal type of an enclosing generic unit or of
--  a formal package have the subprograms of the ancestor of the latter, with
--  null or the ancestor, in all the instances: three levels, records, integers,
--  tagged types (whose overriding subprograms are called) and private types.

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: ancestor
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.Q R
--  OUTPUT: P.S I 2 FALSE
--  OUTPUT: P.S T TRUE
--  OUTPUT: P.Q T
--  OUTPUT: P.S V TRUE
--  OUTPUT: P.Q V
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.Q R
--  OUTPUT: P.S I 3 FALSE
--  OUTPUT: P.S T TRUE
--  OUTPUT: P.Q T
--  OUTPUT: P.S V TRUE
--  OUTPUT: P.Q V
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.S R TRUE
--  OUTPUT: derived
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.Q R
--  OUTPUT: P.S I 2 FALSE
--  OUTPUT: P.S T TRUE
--  OUTPUT: O.Q T
--  OUTPUT: P.S V TRUE
--  OUTPUT: P.Q V
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.Q R
--  OUTPUT: P.S I 3 FALSE
--  OUTPUT: P.S T TRUE
--  OUTPUT: O.Q T
--  OUTPUT: P.S V TRUE
--  OUTPUT: P.Q V
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.S R TRUE
--  OUTPUT: overriding
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.Q R
--  OUTPUT: P.S I 2 FALSE
--  OUTPUT: P.S T TRUE
--  OUTPUT: O.Q T
--  OUTPUT: P.S V TRUE
--  OUTPUT: P.Q V
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.Q R
--  OUTPUT: P.S I 3 FALSE
--  OUTPUT: P.S T TRUE
--  OUTPUT: O.Q T
--  OUTPUT: P.S V TRUE
--  OUTPUT: P.Q V
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.S R TRUE
--  OUTPUT: from outside
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.Q R
--  OUTPUT: P.S I 2 FALSE
--  OUTPUT: P.S T TRUE
--  OUTPUT: O.Q T
--  OUTPUT: P.S V TRUE
--  OUTPUT: P.Q V
--  OUTPUT: P.S R FALSE
--  OUTPUT: P.Q R
--  OUTPUT: P.S I 3 FALSE
--  OUTPUT: P.S T TRUE
--  OUTPUT: O.Q T
--  OUTPUT: P.S V TRUE
--  OUTPUT: P.Q V

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Inherit_Nested is

   package P is
      type R is record
         K : Integer := 1;
      end record;
      procedure S (Y : R; X : null or R);
      function F (Y : R) return null or R;
      procedure Q (Y : R);

      type I is range 0 .. 10;
      procedure S (Y : I; X : null or I);
      function F (Y : I) return null or I;

      type T is tagged record
         K : Integer := 1;
      end record;
      procedure S (Y : T; X : null or T);
      procedure Q (Y : T);

      type V is private;
      procedure S (Y : V; X : null or V);
      procedure Q (Y : V);
   private
      type V is record
         K : Integer := 1;
      end record;
   end P;

   package body P is
      procedure S (Y : R; X : null or R) is
      begin
         Put_Line ("P.S R " & Boolean'Image (X = null));
      end S;
      function F (Y : R) return null or R is (Y);
      procedure Q (Y : R) is
      begin
         Put_Line ("P.Q R");
      end Q;

      procedure S (Y : I; X : null or I) is
      begin
         Put_Line ("P.S I" & Y'Image & " " & Boolean'Image (X = null));
      end S;
      function F (Y : I) return null or I is (Y);

      procedure S (Y : T; X : null or T) is
      begin
         Put_Line ("P.S T " & Boolean'Image (X = null));
      end S;
      procedure Q (Y : T) is
      begin
         Put_Line ("P.Q T");
      end Q;

      procedure S (Y : V; X : null or V) is
      begin
         Put_Line ("P.S V " & Boolean'Image (X = null));
      end S;
      procedure Q (Y : V) is
      begin
         Put_Line ("P.Q V");
      end Q;
   end P;

   package O is
      type R is new P.R;
      type I is new P.I range 1 .. 5;
      type T is new P.T with null record;
      overriding procedure Q (Y : T);
      type V is new P.V;

      type R2 is new R;
      overriding procedure S (Y : R2; X : null or R2);
      type I2 is new I;
      overriding procedure S (Y : I2; X : null or I2);
   end O;

   package body O is
      procedure Q (Y : T) is
      begin
         Put_Line ("O.Q T");
      end Q;
      procedure S (Y : R2; X : null or R2) is
      begin
         Put_Line ("O.S R2");
      end S;
      procedure S (Y : I2; X : null or I2) is
      begin
         Put_Line ("O.S I2");
      end S;
   end O;

   generic
      type R1 is new P.R;
      type I1 is new P.I;
      type T1 is new P.T with private;
      type V1 is new P.V;
   package G is
      procedure Go;

      generic
         type R2 is new R1;
         type I2 is new I1;
         type T2 is new T1 with private;
         type V2 is new V1;
      package H is
         procedure Go;

         generic
            type R3 is new R2;
            type I3 is new I2;
            type T3 is new T2 with private;
            type V3 is new V2;
         package K is
            procedure Go;
         end K;
      end H;

      generic
         with package FH is new H (<>);
      procedure L;
   end G;

   package body G is
      package body H is
         package body K is
            procedure Go is
               R  : R3;
               T  : T3;
               V  : V3;
               XR : null or P.R := F (R);
               XI : null or P.I := F (I3'(3));
               XT : null or P.T;
               XV : null or P.V;
            begin
               S (R, XR);
               Q (R);
               S (I3'(3), XI);
               S (T, XT);
               Q (T);
               S (V, XV);
               Q (V);
            end Go;
         end K;

         procedure Go is
            R  : R2;
            T  : T2;
            V  : V2;
            XR : null or P.R := F (R);
            XI : null or P.I := F (I2'(2));
            XT : null or P.T;
            XV : null or P.V;
         begin
            S (R, XR);
            Q (R);
            S (I2'(2), XI);
            S (T, XT);
            Q (T);
            S (V, XV);
            Q (V);
         end Go;
      end H;

      procedure L is
         use FH;

         generic
            type R3 is new FH.R2;
         procedure M;

         procedure M is
            R : R3;
            X : null or P.R := F (R);
         begin
            S (R, X);
         end M;

         procedure MI is new M (FH.R2);
         R : FH.R2;
         X : null or P.R;
      begin
         MI;
         S (R, X);
      end L;

      package HI is new H (R1, I1, T1, V1);
      package KI is new HI.K (R1, I1, T1, V1);
      procedure LI is new L (HI);

      procedure Go is
      begin
         HI.Go;
         KI.Go;
         LI;
      end Go;
   end G;

   package G1 is new G (P.R, P.I, P.T, P.V);
   package G2 is new G (O.R, O.I, O.T, O.V);
   package G3 is new G (O.R2, O.I2, O.T, O.V);
   package H3 is new G2.H (O.R, O.I, O.T, O.V);
   package K3 is new H3.K (O.R, O.I, O.T, O.V);

begin
   Put_Line ("ancestor");
   G1.Go;
   Put_Line ("derived");
   G2.Go;
   Put_Line ("overriding");
   G3.Go;
   Put_Line ("from outside");
   H3.Go;
   K3.Go;
end Opt_Inherit_Nested;
