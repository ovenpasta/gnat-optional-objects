--  Attributes of optional scalar types: illegal uses (IL) and those that are
--  not yet supported (NS)

procedure Opt_Type_Attr_Reject is
   type T is null or range 1 .. 100;
   type E is null or (Red, Green);
   type F is null or digits 5;
   type V is range 1 .. 9;
   subtype O is null or V;
   subtype Even is T with Predicate => Even = null or else Even = 4;
   subtype Late is T range 1 .. 5;
   subtype Small is T range 1 .. 5;

   X : T := 3;
   Y : O := 3;
   R : E := Red;
   S : String := "3";
   N : Integer;
   B : Boolean;
   C1 : constant := T'Pos (X);                                    --  IL
   C2 : constant := T'Succ (T'Val (300));                         --  IL
   C3 : constant Integer := T'Pos (Late'Last);
   pragma Predicate (Late, Late = null or else Late = 4);         --  NS
   U1 : T'Base;                                                   --  NS
   U2 : O'Base;                                                   --  NS
begin
   N := Integer (T'Base'Size);                                    --  NS
   B := T'Base'Image (3) = "";                                    --  NS
   X := T'Base'Value ("3");                                       --  NS
   X := T'Base (X);                                               --  NS
   N := T'Pos (R);                                                --  IL
   X := T'Succ (R);                                               --  IL
   X := T'Succ (null);                          --  NS (always raises)
   X := T'Succ;                                                   --  IL
   X := T'Succ (1, 2);                                            --  IL
   N := T'Modulus;                                                --  IL
   N := F'Pos (1.0);                                              --  IL
   X := T'Truncation (X);                                         --  IL
   B := T'Image (R) = "";                                         --  IL
   B := T'Image = "";                                             --  IL
   X := T'Value (3);                                              --  IL
   R := T'Value (S);                                              --  IL
   N := Even'Pos (X);                                             --  NS
   X := Even'Value (S);                                           --  NS
   B := Even'Image (X) = "";                                      --  NS
   X := Even'First;                                               --  IL
   B := T'Valid (X);                                              --  NS
   B := X'Valid;                                                  --  NS
   B := X in Late;
   B := E'Valid_Value (S);                                        --  NS
   N := T'Machine_Size;                                           --  NS
   for J in T loop null; end loop;                                --  IL
   for J in Small'Range loop null; end loop;
   Y := O'Succ (R);                                               --  IL
end Opt_Type_Attr_Reject;

--  TEST: error -gnatX0 -gnatf -gnatws
--  EXPECT: opt_type_attr_reject.adb:20:21: error: non-static expression used in number declaration
--  EXPECT: opt_type_attr_reject.adb:20:28: error: "X" is not static constant or named number (RM 4.9(5))
--  EXPECT: opt_type_attr_reject.adb:21:21: error: non-static expression used in number declaration
--  EXPECT: opt_type_attr_reject.adb:21:30: error: Val expression out of range
--  EXPECT: opt_type_attr_reject.adb:21:30: error: static expression fails Constraint_Check
--  EXPECT: opt_type_attr_reject.adb:21:30: error: expression raises exception, cannot be static (RM 4.9(34))
--  EXPECT: opt_type_attr_reject.adb:23:04: error: predicate of "Late" is not yet supported after use of the optional subtype with "not null" or a constraint
--  EXPECT: opt_type_attr_reject.adb:24:09: error: Base attribute is not yet supported for a type that includes null
--  EXPECT: opt_type_attr_reject.adb:25:09: error: prefix of Base attribute must be scalar type
--  EXPECT: opt_type_attr_reject.adb:27:19: error: attribute "Base" is not yet supported for a type that includes null
--  EXPECT: opt_type_attr_reject.adb:28:10: error: attribute "Base" is not yet supported for a type that includes null
--  EXPECT: opt_type_attr_reject.adb:29:10: error: attribute "Base" is not yet supported for a type that includes null
--  EXPECT: opt_type_attr_reject.adb:30:10: error: attribute "Base" is not yet supported for a type that includes null
--  EXPECT: opt_type_attr_reject.adb:31:16: error: expected type not null "T" defined at line 5
--  EXPECT: opt_type_attr_reject.adb:31:16: error: found type "E" defined at line 6
--  EXPECT: opt_type_attr_reject.adb:32:17: error: expected type not null "T" defined at line 5
--  EXPECT: opt_type_attr_reject.adb:32:17: error: found type "E" defined at line 6
--  EXPECT: opt_type_attr_reject.adb:33:17: error: expected type not null "T" defined at line 5
--  EXPECT: opt_type_attr_reject.adb:33:17: error: found type universal access
--  EXPECT: opt_type_attr_reject.adb:34:10: error: missing argument for "Succ" attribute
--  EXPECT: opt_type_attr_reject.adb:35:20: error: unexpected argument for "Succ" attribute
--  EXPECT: opt_type_attr_reject.adb:36:09: error: prefix of "Modulus" attribute must be modular integer type
--  EXPECT: opt_type_attr_reject.adb:37:09: error: prefix of "Pos" attribute must be discrete type
--  EXPECT: opt_type_attr_reject.adb:38:09: error: prefix of "Truncation" attribute must be float type
--  EXPECT: opt_type_attr_reject.adb:39:18: error: expected type "T" defined at line 5
--  EXPECT: opt_type_attr_reject.adb:39:18: error: found type "E" defined at line 6
--  EXPECT: opt_type_attr_reject.adb:40:10: error: missing argument for "Image" attribute
--  EXPECT: opt_type_attr_reject.adb:41:18: error: expected type "Standard.String"
--  EXPECT: opt_type_attr_reject.adb:41:18: error: found type universal integer
--  EXPECT: opt_type_attr_reject.adb:42:10: error: expected type "E" defined at line 6
--  EXPECT: opt_type_attr_reject.adb:42:10: error: found type "T" defined at line 5
--  EXPECT: opt_type_attr_reject.adb:43:13: error: attribute "Pos" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_type_attr_reject.adb:44:13: error: attribute "Value" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_type_attr_reject.adb:45:13: error: attribute "Image" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_type_attr_reject.adb:46:13: error: attribute "First" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_type_attr_reject.adb:47:10: error: attribute "Valid" is not yet supported for a type that includes null
--  EXPECT: opt_type_attr_reject.adb:48:09: error: object for "Valid" attribute must be of scalar type
--  EXPECT: opt_type_attr_reject.adb:50:10: error: attribute "Valid_Value" is not yet supported for a type that includes null
--  EXPECT: opt_type_attr_reject.adb:51:10: error: attribute "Machine_Size" is not yet supported for a type that includes null
--  EXPECT: opt_type_attr_reject.adb:52:13: error: expected a discrete type
--  EXPECT: opt_type_attr_reject.adb:52:13: error: found type "T" defined at line 5
--  EXPECT: opt_type_attr_reject.adb:52:13: error: discrete type required for index
--  EXPECT: opt_type_attr_reject.adb:54:17: error: expected type "V" defined at line 8
--  EXPECT: opt_type_attr_reject.adb:54:17: error: found type "E" defined at line 6
--  ERRORS: 44
