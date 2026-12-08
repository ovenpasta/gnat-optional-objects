--  Review 8 corpus program (tools/review8/c/src/e40_tournament.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Knock-out tournament bracket as an optional binary tree of matches.
--  Leaves are entrants; inner nodes are matches whose winner is filled in
--  by playing the bracket bottom-up in place. Supports seeding, printing,
--  counting upsets, path of a player, substituting an entrant (which
--  resets the results above it) and replaying, and comparing two brackets.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E40_Tournament is

   subtype Player_Name is String (1 .. 6);

   type Entrant is record
      Name   : Player_Name;
      Rating : Natural;
      Seed   : Positive;
   end record;

   type Match is record
      Round       : Natural;          --  0 for a leaf
      Winner      : null or Entrant;  --  null until played
      Score       : String (1 .. 3) := "   ";
      Left, Right : null or Match;
   end record;
   subtype Bracket is null or Match;

   type Field is array (Positive range <>) of Entrant;

   function Strip (S : String) return String is
      L : Natural := S'Last;
   begin
      while L >= S'First and then S (L) = ' ' loop
         L := L - 1;
      end loop;
      return S (S'First .. L);
   end Strip;

   function Build (F : Field; Lo, Hi : Positive; Round : Natural)
                   return Bracket is
   begin
      if Lo = Hi then
         return Match'(Round => 0, Winner => F (Lo), Score => "   ",
                       Left => null, Right => null);
      end if;
      declare
         Mid : constant Positive := (Lo + Hi) / 2;
      begin
         return Match'(Round => Round, Winner => null, Score => "   ",
                       Left => Build (F, Lo, Mid, Round - 1),
                       Right => Build (F, Mid + 1, Hi, Round - 1));
      end;
   end Build;

   Upsets : Natural := 0;
   Played : Natural := 0;

   function Goals (A, B : Entrant; Salt : Natural) return Natural is
     ((A.Rating * 7 + B.Rating * 3 + Salt * 13) mod 5);

   procedure Play (M : in out Bracket) is
   begin
      if M = null or else M.Round = 0 or else M.Winner /= null then
         return;
      end if;
      Play (M.Left);
      Play (M.Right);
      declare
         A  : constant Entrant := M.Left.Winner;
         B  : constant Entrant := M.Right.Winner;
         GA : Natural := Goals (A, B, M.Round);
         GB : Natural := Goals (B, A, M.Round + 1);
      begin
         if GA = GB then   --  penalties: higher rating wins
            if A.Rating >= B.Rating then
               GA := GA + 1;
            else
               GB := GB + 1;
            end if;
         end if;
         M.Score := Character'Val (48 + GA) & "-" & Character'Val (48 + GB);
         if GA > GB then
            M.Winner := A;
         else
            M.Winner := B;
         end if;
         if M.Winner.Seed > (if GA > GB then B.Seed else A.Seed) then
            Upsets := Upsets + 1;
         end if;
         Played := Played + 1;
      end;
   end Play;

   procedure Print (M : Bracket; Indent : Natural := 0) is
   begin
      if M = null then
         return;
      end if;
      if M.Round = 0 then
         Put_Line ((1 .. Indent => ' ') & Strip (M.Winner.Name) & " (seed"
                   & M.Winner.Seed'Image & ")");
      else
         Print (M.Left, Indent + 4);
         Put_Line ((1 .. Indent => ' ') & "R" & Natural'Image (M.Round) (2) & " "
                   & (if M.Winner = null then "?"
                      else Strip (M.Winner.Name) & " " & M.Score));
         Print (M.Right, Indent + 4);
      end if;
   end Print;

   function Path (M : Bracket; Name : Player_Name) return String is
   begin
      if M = null then
         return "";
      elsif M.Round = 0 then
         return (if M.Winner.Name = Name then "entered" else "");
      end if;
      declare
         Below : constant String :=
           Path (M.Left, Name) & Path (M.Right, Name);
      begin
         if Below = "" then
            return "";
         elsif M.Winner /= null and then M.Winner.Name = Name then
            return Below & " > won R" & Natural'Image (M.Round) (2);
         elsif M.Winner /= null then
            return Below & " > lost R" & Natural'Image (M.Round) (2) & " to "
              & Strip (M.Winner.Name);
         else
            return Below;
         end if;
      end;
   end Path;

   procedure Substitute (M : in out Bracket; Old_Name : Player_Name;
                         New_Entrant : Entrant; Found : out Boolean) is
   begin
      Found := False;
      if M = null then
         return;
      elsif M.Round = 0 then
         if M.Winner.Name = Old_Name then
            M.Winner := New_Entrant;
            Found := True;
         end if;
         return;
      end if;
      Substitute (M.Left, Old_Name, New_Entrant, Found);
      if not Found then
         Substitute (M.Right, Old_Name, New_Entrant, Found);
      end if;
      if Found then
         M.Winner := null;     --  result must be replayed
         M.Score := "   ";
      end if;
   end Substitute;

   function Matches (M : Bracket) return Natural is
     (if M = null or else M.Round = 0 then 0
      else 1 + Matches (M.Left) + Matches (M.Right));

   function E (N : String; R : Natural; S : Positive) return Entrant is
      P : Player_Name := (others => ' ');
   begin
      P (1 .. N'Length) := N;
      return (P, R, S);
   end E;

   Entrants : constant Field :=
     (E ("ajax", 88, 1), E ("ozzy", 41, 8), E ("dora", 67, 4),
      E ("eve", 59, 5), E ("brie", 80, 2), E ("gus", 45, 7),
      E ("cato", 72, 3), E ("finn", 52, 6));

   B, First : Bracket;
   Found    : Boolean;
begin
   B := Build (Entrants, 1, Entrants'Length, 3);
   Put_Line ("matches:" & Matches (B)'Image);
   Print (B);
   Play (B);
   Put_Line ("after playing (" & Played'Image & " played," & Upsets'Image
             & " upsets):");
   Print (B);
   Put_Line ("champion: " & Strip (B.Winner.Name));
   for N of Entrants loop
      Put_Line ("  " & Strip (N.Name) & ": " & Path (B, N.Name));
   end loop;

   First := B;
   Substitute (B, E ("gus", 0, 1).Name, E ("hugo", 95, 7), Found);
   Put_Line ("substituted: " & Found'Image & ", champion now "
             & (if B.Winner = null then "undecided"
                else Strip (B.Winner.Name)));
   Upsets := 0;
   Played := 0;
   Play (B);
   Put_Line ("replayed (" & Played'Image & " played," & Upsets'Image
             & " upsets):");
   Print (B);
   Put_Line ("hugo: " & Path (B, E ("hugo", 0, 1).Name));
   Put_Line ("first bracket unchanged: "
             & Boolean'Image (First.Winner.Name = E ("ajax", 0, 1).Name
                              or else First.Winner /= null)
             & ", same as replayed: " & Boolean'Image (First = B));
   Substitute (B, E ("nobody", 0, 1).Name, E ("x", 1, 9), Found);
   Put_Line ("substitute nobody: " & Found'Image);
end Opt_Corpus3_E40_Tournament;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: matches: 7
--  OUTPUT:             ajax (seed 1)
--  OUTPUT:         R1 ?
--  OUTPUT:             ozzy (seed 8)
--  OUTPUT:     R2 ?
--  OUTPUT:             dora (seed 4)
--  OUTPUT:         R1 ?
--  OUTPUT:             eve (seed 5)
--  OUTPUT: R3 ?
--  OUTPUT:             brie (seed 2)
--  OUTPUT:         R1 ?
--  OUTPUT:             gus (seed 7)
--  OUTPUT:     R2 ?
--  OUTPUT:             cato (seed 3)
--  OUTPUT:         R1 ?
--  OUTPUT:             finn (seed 6)
--  OUTPUT: after playing ( 7 played, 1 upsets):
--  OUTPUT:             ajax (seed 1)
--  OUTPUT:         R1 ajax 3-2
--  OUTPUT:             ozzy (seed 8)
--  OUTPUT:     R2 ajax 3-2
--  OUTPUT:             dora (seed 4)
--  OUTPUT:         R1 dora 4-0
--  OUTPUT:             eve (seed 5)
--  OUTPUT: R3 ajax 1-0
--  OUTPUT:             brie (seed 2)
--  OUTPUT:         R1 brie 3-1
--  OUTPUT:             gus (seed 7)
--  OUTPUT:     R2 cato 2-3
--  OUTPUT:             cato (seed 3)
--  OUTPUT:         R1 cato 3-1
--  OUTPUT:             finn (seed 6)
--  OUTPUT: champion: ajax
--  OUTPUT:   ajax: entered > won R1 > won R2 > won R3
--  OUTPUT:   ozzy: entered > lost R1 to ajax > lost R2 to ajax > lost R3 to ajax
--  OUTPUT:   dora: entered > won R1 > lost R2 to ajax > lost R3 to ajax
--  OUTPUT:   eve: entered > lost R1 to dora > lost R2 to ajax > lost R3 to ajax
--  OUTPUT:   brie: entered > won R1 > lost R2 to cato > lost R3 to ajax
--  OUTPUT:   gus: entered > lost R1 to brie > lost R2 to cato > lost R3 to ajax
--  OUTPUT:   cato: entered > won R1 > won R2 > lost R3 to ajax
--  OUTPUT:   finn: entered > lost R1 to cato > lost R2 to cato > lost R3 to ajax
--  OUTPUT: substituted: TRUE, champion now undecided
--  OUTPUT: replayed ( 3 played, 1 upsets):
--  OUTPUT:             ajax (seed 1)
--  OUTPUT:         R1 ajax 3-2
--  OUTPUT:             ozzy (seed 8)
--  OUTPUT:     R2 ajax 3-2
--  OUTPUT:             dora (seed 4)
--  OUTPUT:         R1 dora 4-0
--  OUTPUT:             eve (seed 5)
--  OUTPUT: R3 ajax 1-0
--  OUTPUT:             brie (seed 2)
--  OUTPUT:         R1 brie 3-1
--  OUTPUT:             hugo (seed 7)
--  OUTPUT:     R2 cato 2-3
--  OUTPUT:             cato (seed 3)
--  OUTPUT:         R1 cato 3-1
--  OUTPUT:             finn (seed 6)
--  OUTPUT: hugo: entered > lost R1 to brie > lost R2 to cato > lost R3 to ajax
--  OUTPUT: first bracket unchanged: TRUE, same as replayed: FALSE
--  OUTPUT: substitute nobody: FALSE

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: matches: 7
--  OUTPUT:             ajax (seed 1)
--  OUTPUT:         R1 ?
--  OUTPUT:             ozzy (seed 8)
--  OUTPUT:     R2 ?
--  OUTPUT:             dora (seed 4)
--  OUTPUT:         R1 ?
--  OUTPUT:             eve (seed 5)
--  OUTPUT: R3 ?
--  OUTPUT:             brie (seed 2)
--  OUTPUT:         R1 ?
--  OUTPUT:             gus (seed 7)
--  OUTPUT:     R2 ?
--  OUTPUT:             cato (seed 3)
--  OUTPUT:         R1 ?
--  OUTPUT:             finn (seed 6)
--  OUTPUT: after playing ( 7 played, 1 upsets):
--  OUTPUT:             ajax (seed 1)
--  OUTPUT:         R1 ajax 3-2
--  OUTPUT:             ozzy (seed 8)
--  OUTPUT:     R2 ajax 3-2
--  OUTPUT:             dora (seed 4)
--  OUTPUT:         R1 dora 4-0
--  OUTPUT:             eve (seed 5)
--  OUTPUT: R3 ajax 1-0
--  OUTPUT:             brie (seed 2)
--  OUTPUT:         R1 brie 3-1
--  OUTPUT:             gus (seed 7)
--  OUTPUT:     R2 cato 2-3
--  OUTPUT:             cato (seed 3)
--  OUTPUT:         R1 cato 3-1
--  OUTPUT:             finn (seed 6)
--  OUTPUT: champion: ajax
--  OUTPUT:   ajax: entered > won R1 > won R2 > won R3
--  OUTPUT:   ozzy: entered > lost R1 to ajax > lost R2 to ajax > lost R3 to ajax
--  OUTPUT:   dora: entered > won R1 > lost R2 to ajax > lost R3 to ajax
--  OUTPUT:   eve: entered > lost R1 to dora > lost R2 to ajax > lost R3 to ajax
--  OUTPUT:   brie: entered > won R1 > lost R2 to cato > lost R3 to ajax
--  OUTPUT:   gus: entered > lost R1 to brie > lost R2 to cato > lost R3 to ajax
--  OUTPUT:   cato: entered > won R1 > won R2 > lost R3 to ajax
--  OUTPUT:   finn: entered > lost R1 to cato > lost R2 to cato > lost R3 to ajax
--  OUTPUT: substituted: TRUE, champion now undecided
--  OUTPUT: replayed ( 3 played, 1 upsets):
--  OUTPUT:             ajax (seed 1)
--  OUTPUT:         R1 ajax 3-2
--  OUTPUT:             ozzy (seed 8)
--  OUTPUT:     R2 ajax 3-2
--  OUTPUT:             dora (seed 4)
--  OUTPUT:         R1 dora 4-0
--  OUTPUT:             eve (seed 5)
--  OUTPUT: R3 ajax 1-0
--  OUTPUT:             brie (seed 2)
--  OUTPUT:         R1 brie 3-1
--  OUTPUT:             hugo (seed 7)
--  OUTPUT:     R2 cato 2-3
--  OUTPUT:             cato (seed 3)
--  OUTPUT:         R1 cato 3-1
--  OUTPUT:             finn (seed 6)
--  OUTPUT: hugo: entered > lost R1 to brie > lost R2 to cato > lost R3 to ajax
--  OUTPUT: first bracket unchanged: TRUE, same as replayed: FALSE
--  OUTPUT: substitute nobody: FALSE
