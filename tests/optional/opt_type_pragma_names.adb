--  A type declared with a null inclusion can have the name of a convention,
--  a check or a policy. Pragmas that use this name do not concern the type.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Type_Pragma_Names is
   type C is null or range 1 .. 5;
   type Check is null or range 1 .. 5;
   type Off is null or (Low, High);
   type Range_Check is null or range 1 .. 5;
   type Time is null or range 1 .. 5;

   pragma Assertion_Policy (Check);
   pragma Style_Checks (Off);
   pragma Optimize (Time);
   pragma Suppress (Range_Check);
   pragma Unsuppress (Range_Check);

   procedure P1 (X : Integer) with Convention => C;
   procedure P2 (X : Integer);
   pragma Convention (C, P2);
   function F3 (X : Integer) return Integer;
   pragma Import (Convention => C, Entity => F3, External_Name => "abs");
   function F4 (X : Integer) return Integer;
   pragma Import (C, F4, "abs");
   type Arr is array (1 .. 3) of Integer with Convention => C;

   procedure P1 (X : Integer) is
   begin
      Put_Line ("P1" & X'Image);
   end P1;

   procedure P2 (X : Integer) is
   begin
      Put_Line ("P2" & X'Image);
   end P2;

   X : C := 3;
   Y : Check;
   Z : constant Off := High;
   A : constant Arr := (4, 5, 6);
begin
   P1 (1);
   P2 (2);
   Put_Line (Integer'Image (F3 (-3) + F4 (-4)));
   Put_Line (Boolean'Image (X = 3 and then Y = null and then Z = High));
   X := null;
   Put_Line (Boolean'Image (X = null) & A (2)'Image);
end Opt_Type_Pragma_Names;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: P1 1
--  OUTPUT: P2 2
--  OUTPUT:  7
--  OUTPUT: TRUE
--  OUTPUT: TRUE 5
