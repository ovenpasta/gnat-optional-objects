--  Images of scalar optionals: "NULL" for null (4.10), otherwise the image of
--  the value; also as components, and in instances

with Ada.Strings.Text_Buffers.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Scalar_Image is
   type Enum is (Red, Green);
   type Fix is delta 0.25 range -10.0 .. 10.0;
   type Dec is delta 0.01 digits 6;
   type Flt is digits 6;
   type Mode is mod 7;
   type Decl is null or range 1 .. 100;
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;
   subtype Opt_Int is null or Integer;
   subtype Opt_Even is null or Even;
   subtype Opt_Fix is null or Fix;
   subtype Own is null or Integer
     with Dynamic_Predicate => Own = null or else Own > 0;

   Bad   : Natural := 0;
   Calls : Natural := 0;

   procedure Check (Id : Integer; Image, Expected : String) is
   begin
      if Image /= Expected or else Image'First /= 1 then
         Bad := Bad + 1;
         Put_Line (Id'Image & ": """ & Image & """");
      end if;
   end Check;

   function Strip (S : String) return String is
      R : String (1 .. S'Length);
      L : Natural := 0;
   begin
      for C of S loop
         if C not in ' ' | ASCII.LF then
            L := L + 1;
            R (L) := C;
         end if;
      end loop;
      return R (1 .. L);
   end Strip;

   function F (X : Opt_Int) return Opt_Int is
   begin
      Calls := Calls + 1;
      return X;
   end F;

   generic
      type T is private;
   package Images is
      function Obj (X : T) return String is (X'Image);
      function Typ (X : T) return String is (T'Image (X));
   end Images;

   package Int_Images is new Images (Opt_Int);
   package Fix_Images is new Images (Opt_Fix);

   type Rec is record
      A : null or Integer;
      B : null or Enum := Green;
   end record;
   type Nested is record
      R : Rec;
      C : null or Mode;
   end record;
   type Arr is array (1 .. 3) of null or Integer;
   type Root is tagged record
      A : null or Integer;
   end record;
   type Ext is new Root with record
      D : null or Flt;
   end record;

   I  : null or Integer;
   E  : null or Enum;
   X  : null or Fix;
   D  : null or Dec;
   G  : null or Flt;
   M  : null or Mode;
   C  : null or Character;
   B  : null or Boolean;
   P  : Opt_Even;
   T  : Decl;
   O  : Own;
   R  : Rec;
   N  : Nested;
   A  : Arr := (1, null, 3);
   V  : null or Integer with Volatile;
   Rt : Root;
   Ex : Ext;
   Nul : constant Opt_Int := null;
   Buf : Ada.Strings.Text_Buffers.Unbounded.Buffer_Type;

   procedure Con (Y : Opt_Int; S : String)
     with Pre => Y'Image = S, Post => Y'Image = S;
   procedure Con (Y : Opt_Int; S : String) is null;
begin
   Check (1, I'Image, "NULL");
   Check (2, E'Image, "NULL");
   Check (3, X'Image, "NULL");
   Check (4, D'Image, "NULL");
   Check (5, G'Image, "NULL");
   Check (6, M'Image, "NULL");
   Check (7, C'Image, "NULL");
   Check (8, B'Image, "NULL");
   Check (9, P'Image, "NULL");
   Check (10, T'Image, "NULL");
   Check (11, O'Image, "NULL");
   Check (12, V'Image, "NULL");
   Check (13, I'Img, "NULL");
   Check (14, Nul'Image, "NULL");
   Check (15, Opt_Int'(null)'Image, "NULL");
   Check (16, Opt_Int'Image (null), "NULL");
   Check (17, R.A'Image & R.B'Image, "NULLGREEN");
   Check (18, A (2)'Image & A (3)'Image, "NULL 3");
   if I'Wide_Image /= "NULL" or else I'Wide_Wide_Image /= "NULL"
     or else Opt_Int'Wide_Image (I) /= "NULL"
   then
      Check (19, "", "NULL");
   end if;

   Check (20, F (null)'Image, "NULL");
   Check (21, F (4)'Image, " 4");
   Check (22, Opt_Int'Image (F (4)), " 4");
   Check (23, Calls'Image, " 3");

   Check (30, Strip (R'Image), "(A=>NULL,B=>GREEN)");
   Check (31, Strip (N'Image), "(R=>(A=>NULL,B=>GREEN),C=>NULL)");
   Check (32, Strip (A'Image), "[1,NULL,3]");
   Check (33, Strip (Rt'Image), "(A=>NULL)");
   Check (34, Strip (Ex'Image), "(A=>NULL,D=>NULL)");
   Opt_Int'Put_Image (Buf, F (null));
   Opt_Int'Put_Image (Buf, F (5));
   Check (35, Buf.Get, "NULL 5");
   Check (36, Calls'Image, " 5");

   Check (40, Int_Images.Obj (null) & Int_Images.Typ (null), "NULLNULL");
   Check (41, Int_Images.Obj (3) & Int_Images.Typ (4), " 3 4");
   Check (42, Fix_Images.Obj (null) & Fix_Images.Typ (1.5), "NULL 1.5");
   Con (null, "NULL");
   Con (6, " 6");

   I := 1; E := Red; X := 0.5; D := 1.25; M := 6; C := 'c'; B := True;
   P := 4; T := 9; O := 8; V := -2; R.A := 7;
   Check (50, I'Image & E'Image & X'Image & D'Image & M'Image & C'Image
     & B'Image, " 1RED 0.5 1.25 6'c'TRUE");
   Check (51, P'Image & T'Image & O'Image & V'Image & I'Img, " 4 9 8-2 1");
   Check (52, Strip (R'Image), "(A=>7,B=>GREEN)");

   if Bad /= 0 then
      raise Program_Error;
   end if;
end Opt_Scalar_Image;

--  TEST: run -gnatX0 -gnata
--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  TEST: run -gnatX0 -gnata -gnatVa -gnato33
