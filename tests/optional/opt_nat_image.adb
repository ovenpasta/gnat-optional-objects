--  Step 2.5 (review3/g/g12.adb, g14.adb): the image and stream attributes
--  of optional objects and of types with optional parts are rejected, since
--  their default implementation would show or stream the internal pointer,
--  unless the attribute is specified for the type (see opt_nat_image_ok.adb,
--  which also shows that they raise Program_Error in instances).

with Ada.Streams.Storage.Unbounded; use Ada.Streams.Storage.Unbounded;

procedure Opt_Nat_Image is
   type Tree is record
      Data        : Integer := 0;
      Left, Right : null or Tree;
   end record;
   subtype OT is null or Tree;
   type R is record
      O : null or Tree;
   end record;
   type A is array (1 .. 2) of R;

   X  : OT := Tree'(1, null, null);
   Z  : Tree := (3, null, null);
   RR : R;
   AA : A;
   S  : aliased Stream_Type;
   I  : Integer;
begin
   I := X'Image'Length;                            --  ERROR
   I := OT'Image (X)'Length;                       --  ERROR
   I := RR'Image'Length;                           --  ERROR
   I := Z'Img'Length;                              --  ERROR
   I := AA'Wide_Image'Length;                      --  ERROR
   I := Z'Wide_Wide_Image'Length;                  --  ERROR
   OT'Write (S'Access, X);                         --  ERROR
   OT'Read (S'Access, X);                          --  ERROR
   Tree'Output (S'Access, Z);                      --  ERROR
   Z := Tree'Input (S'Access);                     --  ERROR
   A'Write (S'Access, AA);                         --  ERROR
   I := X.Data'Image'Length;                       --  OK
   I := X'Size + OT'Object_Size + X'Alignment;     --  OK
end Opt_Nat_Image;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_image.adb:27:10: error: attribute "Image" is not yet supported for optional objects
--  EXPECT: opt_nat_image.adb:28:11: error: attribute "Image" is not yet supported for optional objects
--  EXPECT: opt_nat_image.adb:29:11: error: attribute "Image" is not yet supported for type "R" with optional components
--  EXPECT: opt_nat_image.adb:30:10: error: attribute "Img" is not yet supported for type "Tree" with optional components
--  EXPECT: opt_nat_image.adb:31:11: error: attribute "Wide_Image" is not yet supported for type "A" with optional components
--  EXPECT: opt_nat_image.adb:32:10: error: attribute "Wide_Wide_Image" is not yet supported for type "Tree" with optional components
--  EXPECT: opt_nat_image.adb:33:06: error: attribute "Write" is not yet supported for optional objects
--  EXPECT: opt_nat_image.adb:34:06: error: attribute "Read" is not yet supported for optional objects
--  EXPECT: opt_nat_image.adb:35:08: error: attribute "Output" is not yet supported for type "Tree" with optional components
--  EXPECT: opt_nat_image.adb:36:13: error: attribute "Input" is not yet supported for type "Tree" with optional components
--  EXPECT: opt_nat_image.adb:37:05: error: attribute "Write" is not yet supported for type "A" with optional components
--  NOT-EXPECT: opt_nat_image.adb:38:
--  NOT-EXPECT: opt_nat_image.adb:39:
--  ERRORS: 11
