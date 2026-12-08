--  Legal neighbours of opt_nat_image.adb: the image and stream attributes
--  are allowed for a type with optional parts when they are specified for
--  that type; 'Size and 'Alignment are allowed. In an instance (here of
--  Ada.Containers.Vectors), the default stream attributes of an optional
--  element raise Program_Error instead of streaming the internal pointer.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Vectors;
with Ada.Streams.Storage.Unbounded; use Ada.Streams.Storage.Unbounded;
with Ada.Strings.Text_Buffers;

procedure Opt_Nat_Image_Ok is
   type Tree is record
      Data        : Integer := 0;
      Left, Right : null or Tree;
   end record;
   subtype OT is null or Tree;

   type R is record
      O : null or Tree;
   end record
     with Put_Image => Put_R;

   procedure Put_R
     (S : in out Ada.Strings.Text_Buffers.Root_Buffer_Type'Class; V : R);

   procedure Put_R
     (S : in out Ada.Strings.Text_Buffers.Root_Buffer_Type'Class; V : R) is
   begin
      S.Put (if V.O = null then "none" else "data" & V.O.Data'Image);
   end Put_R;

   type W is record
      O : null or Tree;
   end record;

   procedure Write_W
     (S : not null access Ada.Streams.Root_Stream_Type'Class; V : W);
   for W'Write use Write_W;

   procedure Write_W
     (S : not null access Ada.Streams.Root_Stream_Type'Class; V : W) is
   begin
      Boolean'Write (S, V.O = null);
   end Write_W;

   package V is new Ada.Containers.Vectors (Positive, OT);

   RR : R := (O => Tree'(7, null, null));
   WW : W;
   S  : aliased Stream_Type;
   VV : V.Vector;
begin
   Put_Line (RR'Image);
   W'Write (S'Access, WW);
   Put_Line ("written" & Element_Count (S)'Image);
   Put_Line (Boolean'Image (RR.O'Size > 0 and then OT'Alignment > 0));
   VV.Append (RR.O);
   begin
      V.Vector'Write (S'Access, VV);
      Put_Line ("vector written");
   exception
      when Program_Error => Put_Line ("Program_Error");
   end;
end Opt_Nat_Image_Ok;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: data 7
--  OUTPUT: written 1
--  OUTPUT: TRUE
--  OUTPUT: Program_Error
