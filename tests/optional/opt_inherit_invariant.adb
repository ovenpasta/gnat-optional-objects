--  Type invariants of the parent type and of a derived type that completes a
--  private type, for optional parameters and results of inherited
--  subprograms.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: A1 AE
--  OUTPUT: A2 AE
--  OUTPUT: A3 AE
--  OUTPUT: B1 AE
--  OUTPUT: B2 AE
--  OUTPUT: B3 AE
--  OUTPUT: 4
--  OUTPUT: C1 AE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: A1 AE
--  OUTPUT: A2 AE
--  OUTPUT: A3 AE
--  OUTPUT: B1 AE
--  OUTPUT: B2 AE
--  OUTPUT: B3 AE
--  OUTPUT: 4
--  OUTPUT: C1 AE

--  TEST: run -gnatX0 -gnatVa -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: A1 AE
--  OUTPUT: A2 AE
--  OUTPUT: A3 AE
--  OUTPUT: B1 AE
--  OUTPUT: B2 AE
--  OUTPUT: B3 AE
--  OUTPUT: 4
--  OUTPUT: C1 AE

with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions;
procedure Opt_Inherit_Invariant is
   package P is
      type T is private with Type_Invariant => Ok (T);
      function Ok (X : T) return Boolean;
      procedure Set (X : in out null or T; K : Integer);
      procedure Setp (X : in out T; K : Integer);
      function Get (K : Integer) return null or T;
      function Getp (K : Integer) return T;
      function Img (X : null or T) return String;
   private
      type T is record K : Integer := 1; end record;
      function Ok (X : T) return Boolean is (X.K < 10);
   end P;
   package body P is
      procedure Set (X : in out null or T;
      K : Integer) is begin X := T'(K => K); end;
      procedure Setp (X : in out T; K : Integer) is begin X := T'(K => K); end;
      function Get (K : Integer) return null or T is begin return T'(K => K);
      end;
      function Getp (K : Integer) return T is begin return T'(K => K); end;
      function Img (X : null or T) return String is (if X = null then "null"
         else X.K'Image);
   end P;
   package Q is
      type D is new P.T;
      type D2 is private with Type_Invariant => Num (D2) /= 5;
      function Num (X : D2) return Integer;
      procedure Vis (X : in out null or D2; K : Integer);
   private
      type D2 is new P.T;
      function Num (X : D2) return Integer is (Integer'Value (Img (X)));
   end Q;
   package body Q is
      procedure Vis (X : in out null or D2; K : Integer) is begin Set (X, K);
      end;
   end Q;
   procedure Try (N : String; P : access procedure) is
   begin P.all; Put_Line (N & " ok");
   exception when Ada.Assertions.Assertion_Error => Put_Line (N & " AE"); end;
   X : null or P.T := P.Get (3); Y : null or Q.D := Q.Get (3);
   Z : null or Q.D2; Yp : Q.D := Q.Getp (3);
   Xp : P.T;
   procedure A1 is begin P.Set (X, 4); P.Set (X, 14); end;
   procedure A2 is begin X := P.Get (14); end;
   procedure A3 is begin P.Setp (Xp, 14); end;
   procedure B1 is begin Q.Set (Y, 4); Q.Set (Y, 14); end;
   procedure B2 is begin Y := Q.Get (14); end;
   procedure B3 is begin Q.Setp (Yp, 14); end;
   procedure C1 is begin Q.Vis (Z, 4); Put_Line ("4"); Q.Vis (Z, 5); end;
begin
   Try ("A1", A1'Access); Try ("A2", A2'Access); Try ("A3", A3'Access);
   Try ("B1", B1'Access); Try ("B2", B2'Access); Try ("B3", B3'Access);
   Try ("C1", C1'Access);
end Opt_Inherit_Invariant;
