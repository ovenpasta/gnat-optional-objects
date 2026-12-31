--  'Valid_Scalars and the validity checks of parameters do not look at the
--  value of a null scalar optional, and look at it if it is not null

pragma Initialize_Scalars;
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Unchecked_Conversion;
procedure Opt_Scalar_Valid is
   type En is (A, B, C) with Size => 8;
   for En use (1, 3, 5);
   type T is range 1 .. 10 with Size => 8;

   type Raw is record
      H, V : Character;
   end record;
   type Raw_Array is array (1 .. 2) of Raw;

   type Rec_E is record
      X : null or En;
   end record;
   type Rec_T is record
      X : null or T;
   end record;
   type Arr_T is array (1 .. 2) of null or T;

   function To is new Ada.Unchecked_Conversion (Raw, Rec_E);
   function To is new Ada.Unchecked_Conversion (Raw, Rec_T);
   function To is new Ada.Unchecked_Conversion (Raw_Array, Arr_T);

   type Var (K : Boolean) is record
      case K is
         when True  => Z : null or T;
         when False => W : Integer;
      end case;
   end record;
   type Nest is record
      R : Rec_T;
      Y : Arr_T;
      Q : null or Float;
   end record;
   type Der is new Nest;
   type Tg is tagged record
      X : null or T;
   end record;
   type Tx is new Tg with record
      Y : null or En;
   end record;

   function Valid (R : Rec_E) return Boolean is (R'Valid_Scalars);
   function Valid (R : Rec_T) return Boolean is (R'Valid_Scalars);
   function Valid (R : Arr_T) return Boolean is (R'Valid_Scalars);

   Zero  : constant Character := Character'Val (0);
   One   : constant Character := Character'Val (1);
   Two   : constant Character := Character'Val (2);
   Three : constant Character := Character'Val (3);
   Bad   : constant Character := Character'Val (200);

   V1 : Var (True);
   N  : Nest;
   D  : Der;
   G  : Tg;
   H  : Tx;
   X  : null or T;

   procedure Check (Name : String; Value, Expected : Boolean) is
   begin
      if Value /= Expected then
         Put_Line ("wrong: " & Name);
      end if;
   end Check;

   procedure In_Params (E : null or En; P : Nest; Q : Tx) is
   begin
      Check ("E", E = null, True);
      Check ("P", P.Q = null, True);
      Check ("Q", Q.Y = null, True);
   end In_Params;

   procedure One_Param (E : Rec_T) is
   begin
      Put_Line ("called " & Boolean'Image (E.X = null));
   end One_Param;

begin
   Check ("E null", Valid (Rec_E'(To ((Zero, Bad)))), True);
   Check ("E B", Valid (Rec_E'(To ((One, Three)))), True);
   Check ("T null", Valid (Rec_T'(To ((Zero, Bad)))), True);
   Check ("T 1", Valid (Rec_T'(To ((One, One)))), True);
   Check ("A null", Valid (Arr_T'(To (((Zero, Bad), (One, Two))))), True);
   Check ("Var", V1'Valid_Scalars, True);
   Check ("Nest", N'Valid_Scalars, True);
   Check ("Der", D'Valid_Scalars, True);
   Check ("Tg", G'Valid_Scalars, True);
   Check ("Tx", H'Valid_Scalars, True);
   Check ("X", X'Valid_Scalars, True);
   X := 3;
   N.Y (2) := 7;
   Check ("X = 3", X'Valid_Scalars, True);
   Check ("Nest 7", N'Valid_Scalars, True);
   In_Params (null, N, H);
   One_Param (To ((Zero, Bad)));
   One_Param (To ((One, One)));

   --  An invalid value (with -gnateV, the call fails)

   declare
      V : Boolean;
   begin
      V := Valid (Rec_E'(To ((One, Two))));
      Put_Line (V'Image);
      V := Valid (Rec_T'(To ((One, Bad))));
      Put_Line (V'Image);
      V := Valid (Arr_T'(To (((Zero, Bad), (One, Bad)))));
      Put_Line (V'Image);
      V := Valid (Rec_E'(To ((Two, Three))));
      Put_Line (V'Image);
   exception
      when others => Put_Line ("invalid parameter");
   end;
end Opt_Scalar_Valid;

--  TEST: run -gnatX0
--  OUTPUT: called TRUE
--  OUTPUT: called FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE

--  TEST: run -gnatX0 -O2
--  OUTPUT: called TRUE
--  OUTPUT: called FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT: called TRUE
--  OUTPUT: called FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE
--  OUTPUT: FALSE

--  TEST: run -gnatX0 -gnateV
--  OUTPUT: called TRUE
--  OUTPUT: called FALSE
--  OUTPUT: invalid parameter

--  TEST: run -gnatX0 -gnateV -gnatVa -O2
--  OUTPUT: called TRUE
--  OUTPUT: called FALSE
--  OUTPUT: invalid parameter
