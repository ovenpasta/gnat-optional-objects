--  Names in error messages: for "type T is null or range 1 .. 5", the type of
--  the values is shown as not null "T", never with its internal name.

procedure Opt_Type_Messages is
   type T is null or range 1 .. 5;
   type E is null or (Aa, Bb);
   type M is null or mod 8;
   subtype S is T range 1 .. 3;
   X  : T := Aa;
   Y  : E := 3;
   Z  : E := Cc;
   V  : T := 6;
   I  : Integer := X;
   P  : not null E := Aa;
   W  : not null T := null;
   N  : not null M := 1;
   K  : S := M'(2);
   Q  : Boolean;
   procedure Pp (N : in out not null T) is null;
begin
   P := X;
   X := P;
   Q := X = Y;
   Q := N;
   Pp (P);
   X := (1, 2);
   X := TNV (3);
end Opt_Type_Messages;

--  TEST: error -gnatX0 -gnatf
--  EXPECT: opt_type_messages.adb:9:14: error: expected type "T" defined at line 5
--  EXPECT: opt_type_messages.adb:9:14: error: found type not null "E" defined at line 6
--  EXPECT: opt_type_messages.adb:10:14: error: expected type "E" defined at line 6
--  EXPECT: opt_type_messages.adb:11:14: error: "Cc" is undefined
--  EXPECT: opt_type_messages.adb:12:14: warning: value not in range of type not null "T" defined at line 5
--  EXPECT: opt_type_messages.adb:13:20: error: found type "T" defined at line 5
--  EXPECT: opt_type_messages.adb:15:23: error: expected type not null "T" defined at line 5
--  EXPECT: opt_type_messages.adb:17:
--  EXPECT: opt_type_messages.adb:21:09: error: expected type not null "E" defined at line 6
--  EXPECT: opt_type_messages.adb:21:09: error: found type "T" defined at line 5
--  EXPECT: opt_type_messages.adb:22:09: error: expected type "T" defined at line 5
--  EXPECT: opt_type_messages.adb:22:09: error: found type not null "E" defined at line 6
--  EXPECT: opt_type_messages.adb:23:11: error: left operand has type "T" defined at line 5
--  EXPECT: opt_type_messages.adb:23:11: error: right operand has type "E" defined at line 6
--  EXPECT: opt_type_messages.adb:24:09: error: found type not null "M" defined at line 7
--  EXPECT: opt_type_messages.adb:25:08: error: expected type not null "T" defined at line 5
--  EXPECT: opt_type_messages.adb:27:09: error: "TNV" is undefined
--  NOT-EXPECT: "Tnv"
--  NOT-EXPECT: "Env"
--  NOT-EXPECT: "Mnv"
--  NOT-EXPECT: type derived from
