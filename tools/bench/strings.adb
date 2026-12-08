--  String-heavy benchmark of the interference check (review6 item 2): calls
--  to the run-time library (Ada.Strings.Fixed, Ada.Strings.Unbounded,
--  Ada.Strings.Maps, concatenation, image attributes) with by-reference
--  actuals that are parts of optional objects, in a loop. These calls run
--  no user code: they must take no pin, so the time must be the same with
--  the check on and suppressed.
--
--    strings N : N iterations; prints the time and a checksum

with Ada.Command_Line;      use Ada.Command_Line;
with Ada.Real_Time;         use Ada.Real_Time;
with Ada.Strings.Fixed;     use Ada.Strings.Fixed;
with Ada.Strings.Maps.Constants;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;

procedure Strings is
   type Rec is record
      Name : String (1 .. 32) := (others => 'a');
      Text : Unbounded_String;
      Next : null or Rec;
   end record;

   N     : constant Natural := Natural'Value (Argument (1));
   X     : null or Rec;
   Chk   : Long_Long_Integer := 0;
   Start : constant Time := Clock;
   Buf   : String (1 .. 32);
begin
   X := Rec'(Name => "the quick brown fox jumps over x",
             Text => To_Unbounded_String ("lorem ipsum"),
             Next => Rec'(Name => (others => 'b'), Text => Null_Unbounded_String,
                          Next => null));
   for I in 1 .. N loop
      Chk := Chk + Long_Long_Integer (Index (X.Name, "fox"));
      Chk := Chk + Long_Long_Integer (Ada.Strings.Fixed.Count (X.Name, "o"));
      Buf := Translate (X.Name, Ada.Strings.Maps.Constants.Upper_Case_Map);
      Chk := Chk + Character'Pos (Buf (I mod 32 + 1));
      Append (X.Text, X.Name (1 .. 3));
      if Length (X.Text) > 1000 then
         X.Text := To_Unbounded_String (Slice (X.Text, 1, 10));
      end if;
      Chk := Chk + Long_Long_Integer (Length (X.Text));
      Chk := Chk + Long_Long_Integer
        (Index (To_String (X.Text) & X.Next.Name, "bb"));
      Chk := Chk + Long_Long_Integer (Head (X.Next.Name, 5)'Length);
      Chk := Chk + Long_Long_Integer (Integer'Image (I)'Length);
   end loop;
   Put_Line ("strings:" & Duration'Image (To_Duration (Clock - Start)));
   Put_Line ("checksum" & Chk'Image);
   X := null;
end Strings;
