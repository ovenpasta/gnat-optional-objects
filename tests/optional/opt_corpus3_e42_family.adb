--  Review 8 corpus program (tools/review8/c/src/e42_family.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Genealogy as an N-ary tree in first-child / next-sibling form with
--  optional links. Children are kept in birth order. Operations: add a
--  child under a named parent, find, count descendants, generations,
--  ancestor path, cousins, oldest living descendant, detach a subtree and
--  re-attach it under another person (an adoption), remove a branch,
--  and per-generation statistics.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E42_Family is

   subtype Name is String (1 .. 8);

   type Person is record
      Who         : Name;
      Born        : Positive;
      Died        : Natural := 0;
      First_Child : null or Person;
      Next_Sib    : null or Person;
   end record;
   subtype Family is null or Person;

   function N (S : String) return Name is
      R : Name := (others => ' ');
   begin
      R (1 .. S'Length) := S;
      return R;
   end N;

   function Strip (S : Name) return String is
      L : Natural := S'Last;
   begin
      while L > 0 and then S (L) = ' ' loop
         L := L - 1;
      end loop;
      return S (1 .. L);
   end Strip;

   procedure Insert_Sibling (L : in out Family; P : Person) is
   begin
      if L = null or else P.Born < L.Born then
         declare
            New_P : Person := P;
         begin
            New_P.Next_Sib := L;
            L := New_P;
         end;
      else
         Insert_Sibling (L.Next_Sib, P);
      end if;
   end Insert_Sibling;

   procedure Add_Child (T : in out Family; Parent : Name; Child : Person;
                        Done : out Boolean) is
   begin
      Done := False;
      if T = null then
         return;
      elsif T.Who = Parent then
         Insert_Sibling (T.First_Child, Child);
         Done := True;
      else
         Add_Child (T.First_Child, Parent, Child, Done);
         if not Done then
            Add_Child (T.Next_Sib, Parent, Child, Done);
         end if;
      end if;
   end Add_Child;

   procedure Add (T : in out Family; Parent, Child : String; Born : Positive;
                  Died : Natural := 0) is
      Done : Boolean;
   begin
      Add_Child (T, N (Parent),
                 (Who => N (Child), Born => Born, Died => Died,
                  First_Child => null, Next_Sib => null), Done);
      if not Done then
         Put_Line ("no parent " & Parent & " for " & Child);
      end if;
   end Add;

   function Find (T : Family; Who : Name) return Family is
   begin
      if T = null then
         return null;
      elsif T.Who = Who then
         return T;
      end if;
      declare
         R : constant Family := Find (T.First_Child, Who);
      begin
         return (if R /= null then R else Find (T.Next_Sib, Who));
      end;
   end Find;

   function Descendants (P : Person) return Natural is
      C     : Family := P.First_Child;
      Count : Natural := 0;
   begin
      while C /= null loop
         Count := Count + 1 + Descendants (C);
         C := C.Next_Sib;
      end loop;
      return Count;
   end Descendants;

   function Generations (P : Person) return Positive is
      C   : Family := P.First_Child;
      Max : Natural := 0;
   begin
      while C /= null loop
         Max := Natural'Max (Max, Generations (C));
         C := C.Next_Sib;
      end loop;
      return 1 + Max;
   end Generations;

   function Path_To (T : Family; Who : Name) return String is
   begin
      if T = null then
         return "";
      elsif T.Who = Who then
         return Strip (T.Who);
      end if;
      declare
         Below : constant String := Path_To (T.First_Child, Who);
      begin
         if Below /= "" then
            return Strip (T.Who) & " > " & Below;
         end if;
      end;
      return Path_To (T.Next_Sib, Who);
   end Path_To;

   procedure Print (T : Family; Indent : Natural := 0) is
   begin
      if T /= null then
         Put_Line ((1 .. Indent => ' ') & Strip (T.Who) & " ("
                   & T.Born'Image (2 .. T.Born'Image'Last) & "-"
                   & (if T.Died = 0 then ""
                      else T.Died'Image (2 .. T.Died'Image'Last)) & ")");
         Print (T.First_Child, Indent + 2);
         Print (T.Next_Sib, Indent);
      end if;
   end Print;

   --  Remove the subtree rooted at Who from T and return it in Taken
   procedure Detach (T : in out Family; Who : Name; Taken : out Family) is
   begin
      Taken := null;
      if T = null then
         return;
      elsif T.Who = Who then
         Taken := T;
         Taken.Next_Sib := null;
         T := T.Next_Sib;
      else
         Detach (T.First_Child, Who, Taken);
         if Taken = null then
            Detach (T.Next_Sib, Who, Taken);
         end if;
      end if;
   end Detach;

   procedure Adopt (T : in out Family; Child, New_Parent : String) is
      Sub  : Family;
      Done : Boolean;
   begin
      Detach (T, N (Child), Sub);
      if Sub = null then
         Put_Line ("adopt: no " & Child);
         return;
      end if;
      Add_Child (T, N (New_Parent), Sub, Done);
      Put_Line ("adopt " & Child & " by " & New_Parent & ": " & Done'Image);
      if not Done then
         Put_Line ("  (lost " & Child & " and"
                   & Descendants (Sub)'Image & " descendants)");
      end if;
   end Adopt;

   procedure Children_Of (T : Family; Who : Name; List : out Family) is
      P : constant Family := Find (T, Who);
   begin
      List := (if P = null then null else P.First_Child);
   end Children_Of;

   function Parent_Of (T : Family; Who : Name) return Family is
      C : Family;
   begin
      if T = null then
         return null;
      end if;
      C := T.First_Child;
      while C /= null loop
         if C.Who = Who then
            return T;
         end if;
         C := C.Next_Sib;
      end loop;
      declare
         R : constant Family := Parent_Of (T.First_Child, Who);
      begin
         return (if R /= null then R else Parent_Of (T.Next_Sib, Who));
      end;
   end Parent_Of;

   procedure Cousins (T : Family; Who : Name) is
      P  : constant Family := Parent_Of (T, Who);
      GP : Family;
      Aunt, C : Family;
   begin
      Put ("cousins of " & Strip (Who) & ":");
      if P /= null then
         GP := Parent_Of (T, P.Who);
         if GP /= null then
            Aunt := GP.First_Child;
            while Aunt /= null loop
               if Aunt.Who /= P.Who then
                  C := Aunt.First_Child;
                  while C /= null loop
                     Put (" " & Strip (C.Who));
                     C := C.Next_Sib;
                  end loop;
               end if;
               Aunt := Aunt.Next_Sib;
            end loop;
         end if;
      end if;
      New_Line;
   end Cousins;

   procedure Oldest_Living (T : Family; Best : in out Family) is
   begin
      if T /= null then
         if T.Died = 0 and then (Best = null or else T.Born < Best.Born) then
            Best := Person'(Who => T.Who, Born => T.Born, Died => 0,
                            First_Child => null, Next_Sib => null);
         end if;
         Oldest_Living (T.First_Child, Best);
         Oldest_Living (T.Next_Sib, Best);
      end if;
   end Oldest_Living;

   type Gen_Stats is array (1 .. 8) of Natural;

   procedure Count_Generations (T : Family; Level : Positive;
                                S : in out Gen_Stats) is
   begin
      if T /= null then
         S (Level) := S (Level) + 1;
         Count_Generations (T.First_Child, Level + 1, S);
         Count_Generations (T.Next_Sib, Level, S);
      end if;
   end Count_Generations;

   Tree : Family := Person'(Who => N ("adam"), Born => 1900, Died => 1970,
                            First_Child => null, Next_Sib => null);
   Kids : Family;
   Best : Family;
   Stats : Gen_Stats := (others => 0);
begin
   Add (Tree, "adam", "carl", 1928, 1999);
   Add (Tree, "adam", "bea", 1925, 2010);
   Add (Tree, "adam", "dora", 1931);
   Add (Tree, "bea", "ella", 1950);
   Add (Tree, "bea", "fred", 1948, 2020);
   Add (Tree, "carl", "gina", 1955);
   Add (Tree, "carl", "hank", 1953);
   Add (Tree, "carl", "ivy", 1960);
   Add (Tree, "dora", "jack", 1958);
   Add (Tree, "ella", "kate", 1975);
   Add (Tree, "ella", "liam", 1978);
   Add (Tree, "hank", "mona", 1980);
   Add (Tree, "kate", "nils", 2001);
   Add (Tree, "zed", "olga", 1990);
   Print (Tree);
   Put_Line ("descendants of adam:" & Descendants (Tree)'Image
             & ", generations:" & Generations (Tree)'Image);
   Put_Line ("descendants of carl:"
             & Descendants (Find (Tree, N ("carl")))'Image);
   Put_Line ("path to nils: " & Path_To (Tree, N ("nils")));
   Put_Line ("path to mona: " & Path_To (Tree, N ("mona")));
   Children_Of (Tree, N ("carl"), Kids);
   Put ("children of carl:");
   while Kids /= null loop
      Put (" " & Strip (Kids.Who));
      Kids := Kids.Next_Sib;
   end loop;
   New_Line;
   Cousins (Tree, N ("kate"));
   Cousins (Tree, N ("gina"));
   Cousins (Tree, N ("adam"));
   Oldest_Living (Tree, Best);
   Put_Line ("oldest living: " & Strip (Best.Who) & Best.Born'Image);

   declare
      Before : constant Family := Tree;
   begin
      Adopt (Tree, "ella", "jack");
      Adopt (Tree, "mona", "nils");
      Adopt (Tree, "liam", "nobody");
      Adopt (Tree, "ghost", "adam");
      Print (Tree);
      Put_Line ("path to nils: " & Path_To (Tree, N ("nils")));
      Put_Line ("path to mona: " & Path_To (Tree, N ("mona")));
      Count_Generations (Tree, 1, Stats);
      Put ("per generation:");
      for G in Stats'Range loop
         exit when Stats (G) = 0;
         Put (Stats (G)'Image);
      end loop;
      New_Line;
      Put_Line ("before unchanged: "
                & Boolean'Image (Path_To (Before, N ("nils"))
                                 = "adam > bea > ella > kate > nils")
                & ", same: " & Boolean'Image (Before = Tree));
      declare
         Gone : Family;
      begin
         Detach (Tree, N ("carl"), Gone);
         Put_Line ("removed carl's branch of"
                   & Natural'Image (1 + Descendants (Gone)) & " people");
      end;
      Put_Line ("descendants of adam now:" & Descendants (Tree)'Image);
      Tree := Before;
      Put_Line ("restored, descendants:" & Descendants (Tree)'Image);
   end;
end Opt_Corpus3_E42_Family;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: no parent zed for olga
--  OUTPUT: adam (1900-1970)
--  OUTPUT:   bea (1925-2010)
--  OUTPUT:     fred (1948-2020)
--  OUTPUT:     ella (1950-)
--  OUTPUT:       kate (1975-)
--  OUTPUT:         nils (2001-)
--  OUTPUT:       liam (1978-)
--  OUTPUT:   carl (1928-1999)
--  OUTPUT:     hank (1953-)
--  OUTPUT:       mona (1980-)
--  OUTPUT:     gina (1955-)
--  OUTPUT:     ivy (1960-)
--  OUTPUT:   dora (1931-)
--  OUTPUT:     jack (1958-)
--  OUTPUT: descendants of adam: 13, generations: 5
--  OUTPUT: descendants of carl: 4
--  OUTPUT: path to nils: adam > bea > ella > kate > nils
--  OUTPUT: path to mona: adam > carl > hank > mona
--  OUTPUT: children of carl: hank gina ivy
--  OUTPUT: cousins of kate:
--  OUTPUT: cousins of gina: fred ella jack
--  OUTPUT: cousins of adam:
--  OUTPUT: oldest living: dora 1931
--  OUTPUT: adopt ella by jack: TRUE
--  OUTPUT: adopt mona by nils: TRUE
--  OUTPUT: adopt liam by nobody: FALSE
--  OUTPUT:   (lost liam and 0 descendants)
--  OUTPUT: adopt: no ghost
--  OUTPUT: adam (1900-1970)
--  OUTPUT:   bea (1925-2010)
--  OUTPUT:     fred (1948-2020)
--  OUTPUT:   carl (1928-1999)
--  OUTPUT:     hank (1953-)
--  OUTPUT:     gina (1955-)
--  OUTPUT:     ivy (1960-)
--  OUTPUT:   dora (1931-)
--  OUTPUT:     jack (1958-)
--  OUTPUT:       ella (1950-)
--  OUTPUT:         kate (1975-)
--  OUTPUT:           nils (2001-)
--  OUTPUT:             mona (1980-)
--  OUTPUT: path to nils: adam > dora > jack > ella > kate > nils
--  OUTPUT: path to mona: adam > dora > jack > ella > kate > nils > mona
--  OUTPUT: per generation: 1 3 5 1 1 1 1
--  OUTPUT: before unchanged: TRUE, same: FALSE
--  OUTPUT: removed carl's branch of 4 people
--  OUTPUT: descendants of adam now: 8
--  OUTPUT: restored, descendants: 13

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: no parent zed for olga
--  OUTPUT: adam (1900-1970)
--  OUTPUT:   bea (1925-2010)
--  OUTPUT:     fred (1948-2020)
--  OUTPUT:     ella (1950-)
--  OUTPUT:       kate (1975-)
--  OUTPUT:         nils (2001-)
--  OUTPUT:       liam (1978-)
--  OUTPUT:   carl (1928-1999)
--  OUTPUT:     hank (1953-)
--  OUTPUT:       mona (1980-)
--  OUTPUT:     gina (1955-)
--  OUTPUT:     ivy (1960-)
--  OUTPUT:   dora (1931-)
--  OUTPUT:     jack (1958-)
--  OUTPUT: descendants of adam: 13, generations: 5
--  OUTPUT: descendants of carl: 4
--  OUTPUT: path to nils: adam > bea > ella > kate > nils
--  OUTPUT: path to mona: adam > carl > hank > mona
--  OUTPUT: children of carl: hank gina ivy
--  OUTPUT: cousins of kate:
--  OUTPUT: cousins of gina: fred ella jack
--  OUTPUT: cousins of adam:
--  OUTPUT: oldest living: dora 1931
--  OUTPUT: adopt ella by jack: TRUE
--  OUTPUT: adopt mona by nils: TRUE
--  OUTPUT: adopt liam by nobody: FALSE
--  OUTPUT:   (lost liam and 0 descendants)
--  OUTPUT: adopt: no ghost
--  OUTPUT: adam (1900-1970)
--  OUTPUT:   bea (1925-2010)
--  OUTPUT:     fred (1948-2020)
--  OUTPUT:   carl (1928-1999)
--  OUTPUT:     hank (1953-)
--  OUTPUT:     gina (1955-)
--  OUTPUT:     ivy (1960-)
--  OUTPUT:   dora (1931-)
--  OUTPUT:     jack (1958-)
--  OUTPUT:       ella (1950-)
--  OUTPUT:         kate (1975-)
--  OUTPUT:           nils (2001-)
--  OUTPUT:             mona (1980-)
--  OUTPUT: path to nils: adam > dora > jack > ella > kate > nils
--  OUTPUT: path to mona: adam > dora > jack > ella > kate > nils > mona
--  OUTPUT: per generation: 1 3 5 1 1 1 1
--  OUTPUT: before unchanged: TRUE, same: FALSE
--  OUTPUT: removed carl's branch of 4 people
--  OUTPUT: descendants of adam now: 8
--  OUTPUT: restored, descendants: 13
