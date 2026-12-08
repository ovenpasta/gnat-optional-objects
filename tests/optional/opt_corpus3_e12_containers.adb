--  Review 8 corpus program (tools/review8/c/src/e12_containers.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Library catalogue built on Ada.Containers with optional parts:
--  * Vectors of Book records holding an optional loan record and an
--    optional list of reviews;
--  * Ordered_Maps from author id to Author records holding an optional
--    biography record;
--  * Hashed_Maps from ISBN to shelf records holding an optional tree of
--    copies;
--  * Doubly_Linked_Lists of loan events with optional notes;
--  * Indefinite_Vectors / Indefinite_Ordered_Maps of discriminated
--    records with optional parts;
--  * an optional record that itself holds containers (a "branch" with a
--    vector of indices and a map of counters), copied and compared;
--  * Update_Element, Reference, Replace_Element, Generic_Sorting, cursor
--    loops and "for E of" loops (with in-place modification).

with Ada.Text_IO;                         use Ada.Text_IO;
with Ada.Containers;                      use Ada.Containers;
with Ada.Containers.Vectors;
with Ada.Containers.Ordered_Maps;
with Ada.Containers.Hashed_Maps;
with Ada.Containers.Doubly_Linked_Lists;
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Indefinite_Ordered_Maps;

procedure Opt_Corpus3_E12_Containers is

   subtype Title_Str is String (1 .. 10);

   type Review is record
      Stars : Positive;
      By    : Character;
      Next  : null or Review;
   end record;
   subtype Reviews is null or Review;

   type Loan is record
      Member : Positive;
      Due    : Natural;
   end record;

   type Book is record
      Isbn    : Positive;
      Title   : Title_Str;
      Author  : Positive;
      On_Loan : null or Loan;
      Revs    : Reviews;
   end record;

   package Book_Vectors is new Vectors (Positive, Book);
   use Book_Vectors;

   type Bio is record
      Born    : Integer;
      Country : String (1 .. 2);
   end record;

   type Author is record
      Name  : String (1 .. 6);
      About : null or Bio;
      Books : Natural := 0;
   end record;

   package Author_Maps is new Ordered_Maps (Positive, Author);

   type Copy_Node is record
      Copy_No     : Positive;
      Damaged     : Boolean := False;
      Left, Right : null or Copy_Node;
   end record;
   subtype Copy_Tree is null or Copy_Node;

   type Shelf is record
      Location : Character;
      Copies   : Copy_Tree;
   end record;

   function Hash (K : Positive) return Hash_Type is
     (Hash_Type (K mod 1009));

   package Shelf_Maps is new Hashed_Maps (Positive, Shelf, Hash, "=");

   type Note is record
      Text : String (1 .. 8);
      Next : null or Note;
   end record;

   type Event is record
      Isbn   : Positive;
      Member : Positive;
      Kind   : Character;   --  'L' loan, 'R' return
      Notes  : null or Note;
   end record;

   package Event_Lists is new Doubly_Linked_Lists (Event);

   type Media (Len : Natural) is record
      Label : String (1 .. Len);
      Tags  : null or Note;
   end record;

   package Media_Vectors is new Indefinite_Vectors (Positive, Media);
   package Media_Maps is new Indefinite_Ordered_Maps (String, Media);

   package Index_Vectors is new Vectors (Positive, Positive);
   package Count_Maps is new Ordered_Maps (Character, Natural);

   type Branch is record
      Name    : String (1 .. 4);
      Holding : Index_Vectors.Vector;
      Counts  : Count_Maps.Map;
   end record;

   --  helpers -------------------------------------------------------------

   function Review_Count (R : Reviews) return Natural is
     (if R = null then 0 else 1 + Review_Count (R.Next));

   function Avg_Stars (R : Reviews) return Natural is
      Sum, N : Natural := 0;
      Cur    : Reviews := R;
   begin
      while Cur /= null loop
         Sum := Sum + Cur.Stars;
         N := N + 1;
         Cur := Cur.Next;
      end loop;
      return (if N = 0 then 0 else Sum * 10 / N);
   end Avg_Stars;

   procedure Add_Review (B : in out Book; Stars : Positive; By : Character) is
   begin
      B.Revs := Review'(Stars => Stars, By => By, Next => B.Revs);
   end Add_Review;

   procedure Insert_Copy (T : in out Copy_Tree; No : Positive) is
   begin
      if T = null then
         T := Copy_Node'(Copy_No => No, others => <>);
      elsif No < T.Copy_No then
         Insert_Copy (T.Left, No);
      else
         Insert_Copy (T.Right, No);
      end if;
   end Insert_Copy;

   function Copies (T : Copy_Tree) return Natural is
     (if T = null then 0 else 1 + Copies (T.Left) + Copies (T.Right));

   function Damaged (T : Copy_Tree) return Natural is
     (if T = null then 0
      else Boolean'Pos (T.Damaged) + Damaged (T.Left) + Damaged (T.Right));

   procedure Mark_Damaged (T : in out Copy_Tree; No : Positive) is
   begin
      if T = null then
         return;
      elsif No = T.Copy_No then
         T.Damaged := True;
      elsif No < T.Copy_No then
         Mark_Damaged (T.Left, No);
      else
         Mark_Damaged (T.Right, No);
      end if;
   end Mark_Damaged;

   function Mk_Title (S : String) return Title_Str is
      R : Title_Str := (others => ' ');
   begin
      R (1 .. S'Length) := S;
      return R;
   end Mk_Title;

   function Mk_Note (S : String; Next : null or Note := null) return Note is
      R : Note := (Text => (others => ' '), Next => Next);
   begin
      R.Text (1 .. S'Length) := S;
      return R;
   end Mk_Note;

   function Tag_Count (N : null or Note) return Natural is
     (if N = null then 0 else 1 + Tag_Count (N.Next));

   function By_Title (L, R : Book) return Boolean is (L.Title < R.Title);
   function By_Stars (L, R : Book) return Boolean is
     (Avg_Stars (L.Revs) > Avg_Stars (R.Revs)
      or else (Avg_Stars (L.Revs) = Avg_Stars (R.Revs)
               and then L.Isbn < R.Isbn));

   package Title_Sort is new Book_Vectors.Generic_Sorting (By_Title);
   package Star_Sort is new Book_Vectors.Generic_Sorting (By_Stars);

   Catalog : Vector;
   Authors : Author_Maps.Map;
   Shelves : Shelf_Maps.Map;
   Log     : Event_Lists.List;
   Gallery : Media_Vectors.Vector;
   By_Name : Media_Maps.Map;
   Main_B  : null or Branch;
   Backup  : null or Branch;

   procedure Lend (Isbn : Positive; Member : Positive; Day : Natural) is
   begin
      for B of Catalog loop
         if B.Isbn = Isbn then
            if B.On_Loan = null then
               B.On_Loan := Loan'(Member => Member, Due => Day + 14);
               Log.Append ((Isbn => Isbn, Member => Member, Kind => 'L',
                            Notes => null));
            else
               Log.Append ((Isbn => Isbn, Member => Member, Kind => 'X',
                            Notes => Mk_Note ("busy")));
            end if;
         end if;
      end loop;
   end Lend;

   procedure Give_Back (Isbn : Positive) is
      procedure Clear (B : in out Book) is
      begin
         Log.Append ((Isbn => Isbn, Member => B.On_Loan.Member, Kind => 'R',
                      Notes => (if B.Revs = null then Mk_Note ("no rev")
                                else null)));
         B.On_Loan := null;
      end Clear;
   begin
      for C in Catalog.Iterate loop
         if Element (C).Isbn = Isbn and then Element (C).On_Loan /= null then
            Catalog.Update_Element (C, Clear'Access);
         end if;
      end loop;
   end Give_Back;

   procedure Print_Catalog (Title : String) is
   begin
      Put_Line (Title & ":");
      for B of Catalog loop
         Put ("  " & B.Isbn'Image & " " & B.Title & " by " &
              Authors (B.Author).Name & " revs" &
              Review_Count (B.Revs)'Image & " avg" &
              Avg_Stars (B.Revs)'Image);
         if B.On_Loan /= null then
            Put (" loaned to" & B.On_Loan.Member'Image & " due" &
                 B.On_Loan.Due'Image);
         end if;
         New_Line;
      end loop;
   end Print_Catalog;

begin
   --  authors
   Authors.Insert (1, (Name => "Austen", About => Bio'(1775, "UK"),
                       Books => 0));
   Authors.Insert (2, (Name => "Tolsto", About => Bio'(1828, "RU"),
                       Books => 0));
   Authors.Insert (3, (Name => "Anonym", About => null, Books => 0));

   --  books
   Catalog.Append (Book'(101, Mk_Title ("Emma"), 1, null, null));
   Catalog.Append (Book'(102, Mk_Title ("Persuasion"), 1, null, null));
   Catalog.Append (Book'(201, Mk_Title ("War+Peace"), 2, null, null));
   Catalog.Append (Book'(202, Mk_Title ("Karenina"), 2, null, null));
   Catalog.Append (Book'(301, Mk_Title ("Beowulf"), 3, null, null));

   --  reviews: through Reference, through Update_Element, through for-of
   Add_Review (Catalog.Reference (1), 4, 'a');
   Add_Review (Catalog.Reference (1), 5, 'b');
   declare
      procedure Two (B : in out Book) is
      begin
         Add_Review (B, 3, 'c');
         Add_Review (B, 4, 'd');
      end Two;
   begin
      Catalog.Update_Element (3, Two'Access);
   end;
   for B of Catalog loop
      if B.Author = 2 then
         Add_Review (B, 5, 'e');
      end if;
      declare
         A : Author := Authors (B.Author);
      begin
         A.Books := A.Books + 1;
         Authors.Replace (B.Author, A);
      end;
   end loop;
   Catalog (5).Revs := Review'(Stars => 2, By => 'f', Next => null);

   --  shelves
   for B of Catalog loop
      declare
         S : Shelf := (Location => Character'Val (64 + B.Author),
                       Copies => null);
      begin
         for K in 1 .. B.Isbn mod 4 + 1 loop
            Insert_Copy (S.Copies, (K * 7) mod 5 + K);
         end loop;
         Shelves.Insert (B.Isbn, S);
      end;
   end loop;
   Mark_Damaged (Shelves.Reference (201).Copies, 2);
   declare
      C : constant Shelf_Maps.Cursor := Shelves.Find (102);
      S : Shelf := Shelf_Maps.Element (C);
   begin
      Insert_Copy (S.Copies, 99);
      Shelves.Replace_Element (C, S);
   end;

   Print_Catalog ("catalog");

   Lend (101, 7, 10);
   Lend (201, 8, 11);
   Lend (101, 9, 12);
   Give_Back (101);
   Lend (101, 9, 13);
   Lend (301, 3, 14);
   Give_Back (301);
   Print_Catalog ("after loans");

   Put ("log:");
   for E of Log loop
      Put (" " & E.Kind & E.Isbn'Image & "/" & E.Member'Image);
      if E.Notes /= null then
         Put ("[" & E.Notes.Text & "]");
      end if;
   end loop;
   New_Line;

   --  delete returned events, keep loans
   declare
      C    : Event_Lists.Cursor := Log.First;
      Next : Event_Lists.Cursor;
   begin
      while Event_Lists.Has_Element (C) loop
         Next := Event_Lists.Next (C);
         if Event_Lists.Element (C).Kind /= 'L' then
            Log.Delete (C);
         end if;
         C := Next;
      end loop;
   end;
   Put_Line ("log after purge:" & Log.Length'Image);

   Title_Sort.Sort (Catalog);
   Print_Catalog ("by title");
   Star_Sort.Sort (Catalog);
   Put ("by stars:");
   for B of Catalog loop
      Put (B.Isbn'Image);
   end loop;
   New_Line;

   Put ("shelves:");
   for Isbn of Index_Vectors.Vector'([101, 102, 201, 202, 301]) loop
      Put (Isbn'Image & ":" & Shelves (Isbn).Location &
           Copies (Shelves (Isbn).Copies)'Image & "/" &
           Damaged (Shelves (Isbn).Copies)'Image);
   end loop;
   New_Line;

   Put ("authors:");
   for C in Authors.Iterate loop
      Put (" " & Author_Maps.Element (C).Name &
           Author_Maps.Element (C).Books'Image);
      if Author_Maps.Element (C).About /= null then
         Put (Author_Maps.Element (C).About.Born'Image);
      end if;
   end loop;
   New_Line;

   --  indefinite containers
   Gallery.Append (Media'(Len => 3, Label => "map",
                          Tags => Mk_Note ("old", Mk_Note ("rare"))));
   Gallery.Append (Media'(Len => 6, Label => "poster", Tags => null));
   Gallery.Append (Media'(Len => 5, Label => "photo",
                          Tags => Mk_Note ("bw")));
   for M of Gallery loop
      By_Name.Insert (M.Label, M);
   end loop;
   declare
      procedure Tag (M : in out Media) is
      begin
         M.Tags := Mk_Note ("framed", M.Tags);
      end Tag;
   begin
      Gallery.Update_Element (2, Tag'Access);
      Gallery.Update_Element (3, Tag'Access);
   end;
   Gallery.Replace_Element (1, Media'(Len => 5, Label => "atlas",
                                      Tags => null));
   Put ("gallery:");
   for M of Gallery loop
      Put (" " & M.Label & Tag_Count (M.Tags)'Image);
   end loop;
   New_Line;
   Put ("by name:");
   for C in By_Name.Iterate loop
      Put (" " & Media_Maps.Key (C) &
           Tag_Count (Media_Maps.Element (C).Tags)'Image);
   end loop;
   New_Line;

   --  optional record holding containers
   Main_B := Branch'(Name => "main", Holding => Index_Vectors.Empty_Vector,
                     Counts => Count_Maps.Empty_Map);
   for B of Catalog loop
      Main_B.Holding.Append (B.Isbn);
      declare
         K : constant Character := Authors (B.Author).Name (1);
      begin
         if Main_B.Counts.Contains (K) then
            Main_B.Counts (K) := Main_B.Counts (K) + 1;
         else
            Main_B.Counts.Insert (K, 1);
         end if;
      end;
   end loop;
   Backup := Main_B;
   Main_B.Holding.Delete_Last;
   Main_B.Counts.Exclude ('T');
   Put_Line ("branch holding" & Main_B.Holding.Length'Image &
             " backup" & Backup.Holding.Length'Image &
             " counts" & Main_B.Counts.Length'Image & "/" &
             Backup.Counts.Length'Image & " equal " &
             Boolean'Image (Main_B = Backup));
   Main_B := Backup;
   Put_Line ("restored equal " & Boolean'Image (Main_B = Backup));
   Backup := null;
   Main_B.Holding.Clear;
   Put_Line ("final holding" & Main_B.Holding.Length'Image &
             " backup null " & Boolean'Image (Backup = null));

   --  vector of books: delete and insert in the middle
   Catalog.Delete (2);
   Catalog.Insert (1, Book'(999, Mk_Title ("Inserted"), 3, Loan'(1, 1),
                       Review'(1, 'z', null)));
   Print_Catalog ("final");
end Opt_Corpus3_E12_Containers;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: catalog:
--  OUTPUT:    101 Emma       by Austen revs 2 avg 45
--  OUTPUT:    102 Persuasion by Austen revs 0 avg 0
--  OUTPUT:    201 War+Peace  by Tolsto revs 3 avg 40
--  OUTPUT:    202 Karenina   by Tolsto revs 1 avg 50
--  OUTPUT:    301 Beowulf    by Anonym revs 1 avg 20
--  OUTPUT: after loans:
--  OUTPUT:    101 Emma       by Austen revs 2 avg 45 loaned to 9 due 27
--  OUTPUT:    102 Persuasion by Austen revs 0 avg 0
--  OUTPUT:    201 War+Peace  by Tolsto revs 3 avg 40 loaned to 8 due 25
--  OUTPUT:    202 Karenina   by Tolsto revs 1 avg 50
--  OUTPUT:    301 Beowulf    by Anonym revs 1 avg 20
--  OUTPUT: log: L 101/ 7 L 201/ 8 X 101/ 9[busy    ] R 101/ 7 L 101/ 9 L 301/ 3 R 301/ 3
--  OUTPUT: log after purge: 4
--  OUTPUT: by title:
--  OUTPUT:    301 Beowulf    by Anonym revs 1 avg 20
--  OUTPUT:    101 Emma       by Austen revs 2 avg 45 loaned to 9 due 27
--  OUTPUT:    202 Karenina   by Tolsto revs 1 avg 50
--  OUTPUT:    102 Persuasion by Austen revs 0 avg 0
--  OUTPUT:    201 War+Peace  by Tolsto revs 3 avg 40 loaned to 8 due 25
--  OUTPUT: by stars: 202 101 201 301 102
--  OUTPUT: shelves: 101:A 2/ 0 102:A 4/ 0 201:B 2/ 0 202:B 3/ 0 301:C 2/ 0
--  OUTPUT: authors: Austen 2 1775 Tolsto 2 1828 Anonym 1
--  OUTPUT: gallery: atlas 0 poster 1 photo 2
--  OUTPUT: by name: map 2 photo 1 poster 0
--  OUTPUT: branch holding 4 backup 5 counts 1/ 2 equal FALSE
--  OUTPUT: restored equal TRUE
--  OUTPUT: final holding 0 backup null TRUE
--  OUTPUT: final:
--  OUTPUT:    999 Inserted   by Anonym revs 1 avg 10 loaned to 1 due 1
--  OUTPUT:    202 Karenina   by Tolsto revs 1 avg 50
--  OUTPUT:    201 War+Peace  by Tolsto revs 3 avg 40 loaned to 8 due 25
--  OUTPUT:    301 Beowulf    by Anonym revs 1 avg 20
--  OUTPUT:    102 Persuasion by Austen revs 0 avg 0

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: catalog:
--  OUTPUT:    101 Emma       by Austen revs 2 avg 45
--  OUTPUT:    102 Persuasion by Austen revs 0 avg 0
--  OUTPUT:    201 War+Peace  by Tolsto revs 3 avg 40
--  OUTPUT:    202 Karenina   by Tolsto revs 1 avg 50
--  OUTPUT:    301 Beowulf    by Anonym revs 1 avg 20
--  OUTPUT: after loans:
--  OUTPUT:    101 Emma       by Austen revs 2 avg 45 loaned to 9 due 27
--  OUTPUT:    102 Persuasion by Austen revs 0 avg 0
--  OUTPUT:    201 War+Peace  by Tolsto revs 3 avg 40 loaned to 8 due 25
--  OUTPUT:    202 Karenina   by Tolsto revs 1 avg 50
--  OUTPUT:    301 Beowulf    by Anonym revs 1 avg 20
--  OUTPUT: log: L 101/ 7 L 201/ 8 X 101/ 9[busy    ] R 101/ 7 L 101/ 9 L 301/ 3 R 301/ 3
--  OUTPUT: log after purge: 4
--  OUTPUT: by title:
--  OUTPUT:    301 Beowulf    by Anonym revs 1 avg 20
--  OUTPUT:    101 Emma       by Austen revs 2 avg 45 loaned to 9 due 27
--  OUTPUT:    202 Karenina   by Tolsto revs 1 avg 50
--  OUTPUT:    102 Persuasion by Austen revs 0 avg 0
--  OUTPUT:    201 War+Peace  by Tolsto revs 3 avg 40 loaned to 8 due 25
--  OUTPUT: by stars: 202 101 201 301 102
--  OUTPUT: shelves: 101:A 2/ 0 102:A 4/ 0 201:B 2/ 0 202:B 3/ 0 301:C 2/ 0
--  OUTPUT: authors: Austen 2 1775 Tolsto 2 1828 Anonym 1
--  OUTPUT: gallery: atlas 0 poster 1 photo 2
--  OUTPUT: by name: map 2 photo 1 poster 0
--  OUTPUT: branch holding 4 backup 5 counts 1/ 2 equal FALSE
--  OUTPUT: restored equal TRUE
--  OUTPUT: final holding 0 backup null TRUE
--  OUTPUT: final:
--  OUTPUT:    999 Inserted   by Anonym revs 1 avg 10 loaned to 1 due 1
--  OUTPUT:    202 Karenina   by Tolsto revs 1 avg 50
--  OUTPUT:    201 War+Peace  by Tolsto revs 3 avg 40 loaned to 8 due 25
--  OUTPUT:    301 Beowulf    by Anonym revs 1 avg 20
--  OUTPUT:    102 Persuasion by Austen revs 0 avg 0
