--  Corpus 2 (tools/review7/c/src/d15_hashed_lists.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Library catalogue: Hashed_Maps from ISBN-like keys to Book records that
--  carry an optional chain of loans and an optional review tree; a
--  Doubly_Linked_List of pending Request records with optional notes.
--  Update_Element, Reference, cursor iteration, deletion, reinsertion.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Hashed_Maps;
with Ada.Containers.Doubly_Linked_Lists;

procedure Opt_Corpus2_D15_Hashed_Lists is

   type Loan is record
      Member : Natural;
      Days   : Positive;
      Prev   : null or Loan;
   end record;

   type Review is record
      Stars       : Integer range 1 .. 5;
      Left, Right : null or Review;
   end record;

   type Book is record
      Code    : Natural;
      Title   : String (1 .. 8);
      Loans   : null or Loan;
      Reviews : null or Review;
   end record;

   type Note is record
      Text : String (1 .. 4);
      Next : null or Note;
   end record;

   type Request is record
      Member : Natural;
      Code   : Natural;
      Notes  : null or Note;
   end record;

   function Hash (K : Natural) return Ada.Containers.Hash_Type is
     (Ada.Containers.Hash_Type ((K * 31) mod 1009));

   package Book_Maps is new Ada.Containers.Hashed_Maps
     (Natural, Book, Hash, "=");
   package Request_Lists is new Ada.Containers.Doubly_Linked_Lists (Request);
   use Book_Maps, Request_Lists;

   procedure Add_Review (R : in out null or Review; Stars : Integer) is
   begin
      if R = null then
         R := Review'(Stars => Stars, others => null);
      elsif Stars < R.Stars then
         Add_Review (R.Left, Stars);
      else
         Add_Review (R.Right, Stars);
      end if;
   end Add_Review;

   function Review_Count (R : null or Review) return Natural is
     (if R = null then 0 else 1 + Review_Count (R.Left) + Review_Count (R.Right));

   function Star_Sum (R : null or Review) return Natural is
     (if R = null then 0 else R.Stars + Star_Sum (R.Left) + Star_Sum (R.Right));

   function Loan_Days (L : null or Loan) return Natural is
     (if L = null then 0 else L.Days + Loan_Days (L.Prev));

   function Loan_Count (L : null or Loan) return Natural is
   begin
      return N : Natural := 0 do
         declare
            Cur : null or Loan := L;
         begin
            while Cur /= null loop
               N := N + 1;
               Cur := Cur.Prev;
            end loop;
         end;
      end return;
   end Loan_Count;

   procedure Lend (B : in out Book; Member : Natural; Days : Positive) is
   begin
      B.Loans := Loan'(Member, Days, B.Loans);
   end Lend;

   Catalogue : Map;
   Pending   : List;

   procedure Stock (Code : Natural; Title : String) is
   begin
      Catalogue.Insert (Code, Book'(Code, Title, null, null));
   end Stock;

   procedure Show (Code : Natural) is
      B : constant Book := Catalogue.Element (Code);
   begin
      Put_Line (B.Title & " loans" & Loan_Count (B.Loans)'Image
                & " days" & Loan_Days (B.Loans)'Image
                & " reviews" & Review_Count (B.Reviews)'Image
                & " stars" & Star_Sum (B.Reviews)'Image);
   end Show;

   Total : Natural := 0;
begin
   Stock (101, "Ada RM  ");
   Stock (202, "Rust Bk ");
   Stock (303, "SICP    ");
   Stock (404, "TAOCP 1 ");

   for M in 1 .. 12 loop
      declare
         Code : constant Natural := 101 * (1 + M mod 4);
         procedure Process (K : Natural; B : in out Book) is
         begin
            Lend (B, M, 7 + M mod 5);
            Add_Review (B.Reviews, 1 + (M * K) mod 5);
         end Process;
      begin
         Catalogue.Update_Element (Catalogue.Find (Code), Process'Access);
      end;
   end loop;

   --  modify through a Reference
   declare
      R : constant Book_Maps.Reference_Type := Catalogue.Reference (303);
   begin
      R.Loans.Days := R.Loans.Days + 100;
      Add_Review (R.Reviews, 5);
      R.Loans.Prev := null;          --  forget older loans
   end;

   for C in Catalogue.Iterate loop
      Total := Total + Loan_Days (Element (C).Loans);
   end loop;
   Put_Line ("total days" & Total'Image);
   Show (101); Show (202); Show (303); Show (404);

   --  requests
   for M in 1 .. 6 loop
      Pending.Append (Request'(M, 101 * (1 + M mod 4),
                      (if M mod 2 = 0 then Note'("urg" & Character'Val (48 + M),
                                                  Note'("late", null))
                       else null)));
   end loop;
   Pending.Prepend (Request'(99, 404, Note'("vip!", null)));

   --  process: drop requests whose book has more than 3 loans,
   --  annotate others in place
   declare
      C    : Request_Lists.Cursor := Pending.First;
      Next : Request_Lists.Cursor;
      procedure Annotate (R : in out Request) is
      begin
         R.Notes := Note'("seen", R.Notes);
      end Annotate;
   begin
      while Has_Element (C) loop
         Next := Request_Lists.Next (C);
         if Loan_Count (Catalogue.Element (Element (C).Code).Loans) > 3 then
            Pending.Delete (C);
         else
            Pending.Update_Element (C, Annotate'Access);
         end if;
         C := Next;
      end loop;
   end;

   for R of Pending loop
      Put ("req" & R.Member'Image & " book" & R.Code'Image & " notes:");
      declare
         N : null or Note := R.Notes;
      begin
         while N /= null loop
            Put (" " & N.Text);
            N := N.Next;
         end loop;
      end;
      New_Line;
   end loop;

   --  delete and reinsert a book with its history moved over
   declare
      Old : Book := Catalogue.Element (202);
   begin
      Catalogue.Delete (202);
      Old.Code := 505;
      Old.Title := "Rust 2nd";
      Old.Loans := Old.Loans.Prev;
      Catalogue.Insert (505, Old);
   end;
   Show (505);
   Put_Line ("contains 202 " & Catalogue.Contains (202)'Image
             & " length" & Catalogue.Length'Image
             & " pending" & Pending.Length'Image);
   Pending.Reverse_Elements;
   Put_Line ("first pending member" & Pending.First_Element.Member'Image);
   Catalogue.Clear;
   Pending.Clear;
end Opt_Corpus2_D15_Hashed_Lists;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: total days 190
--  OUTPUT: Ada RM   loans 3 days 30 reviews 3 stars 12
--  OUTPUT: Rust Bk  loans 3 days 26 reviews 3 stars 8
--  OUTPUT: SICP     loans 1 days 107 reviews 4 stars 12
--  OUTPUT: TAOCP 1  loans 3 days 27 reviews 3 stars 12
--  OUTPUT: req 99 book 404 notes: seen vip!
--  OUTPUT: req 1 book 202 notes: seen
--  OUTPUT: req 2 book 303 notes: seen urg2 late
--  OUTPUT: req 3 book 404 notes: seen
--  OUTPUT: req 4 book 101 notes: seen urg4 late
--  OUTPUT: req 5 book 202 notes: seen
--  OUTPUT: req 6 book 303 notes: seen urg6 late
--  OUTPUT: Rust 2nd loans 2 days 15 reviews 3 stars 8
--  OUTPUT: contains 202 FALSE length 4 pending 7
--  OUTPUT: first pending member 6

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: total days 190
--  OUTPUT: Ada RM   loans 3 days 30 reviews 3 stars 12
--  OUTPUT: Rust Bk  loans 3 days 26 reviews 3 stars 8
--  OUTPUT: SICP     loans 1 days 107 reviews 4 stars 12
--  OUTPUT: TAOCP 1  loans 3 days 27 reviews 3 stars 12
--  OUTPUT: req 99 book 404 notes: seen vip!
--  OUTPUT: req 1 book 202 notes: seen
--  OUTPUT: req 2 book 303 notes: seen urg2 late
--  OUTPUT: req 3 book 404 notes: seen
--  OUTPUT: req 4 book 101 notes: seen urg4 late
--  OUTPUT: req 5 book 202 notes: seen
--  OUTPUT: req 6 book 303 notes: seen urg6 late
--  OUTPUT: Rust 2nd loans 2 days 15 reviews 3 stars 8
--  OUTPUT: contains 202 FALSE length 4 pending 7
--  OUTPUT: first pending member 6

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: total days 190
--  OUTPUT: Ada RM   loans 3 days 30 reviews 3 stars 12
--  OUTPUT: Rust Bk  loans 3 days 26 reviews 3 stars 8
--  OUTPUT: SICP     loans 1 days 107 reviews 4 stars 12
--  OUTPUT: TAOCP 1  loans 3 days 27 reviews 3 stars 12
--  OUTPUT: req 99 book 404 notes: seen vip!
--  OUTPUT: req 1 book 202 notes: seen
--  OUTPUT: req 2 book 303 notes: seen urg2 late
--  OUTPUT: req 3 book 404 notes: seen
--  OUTPUT: req 4 book 101 notes: seen urg4 late
--  OUTPUT: req 5 book 202 notes: seen
--  OUTPUT: req 6 book 303 notes: seen urg6 late
--  OUTPUT: Rust 2nd loans 2 days 15 reviews 3 stars 8
--  OUTPUT: contains 202 FALSE length 4 pending 7
--  OUTPUT: first pending member 6

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: total days 190
--  OUTPUT: Ada RM   loans 3 days 30 reviews 3 stars 12
--  OUTPUT: Rust Bk  loans 3 days 26 reviews 3 stars 8
--  OUTPUT: SICP     loans 1 days 107 reviews 4 stars 12
--  OUTPUT: TAOCP 1  loans 3 days 27 reviews 3 stars 12
--  OUTPUT: req 99 book 404 notes: seen vip!
--  OUTPUT: req 1 book 202 notes: seen
--  OUTPUT: req 2 book 303 notes: seen urg2 late
--  OUTPUT: req 3 book 404 notes: seen
--  OUTPUT: req 4 book 101 notes: seen urg4 late
--  OUTPUT: req 5 book 202 notes: seen
--  OUTPUT: req 6 book 303 notes: seen urg6 late
--  OUTPUT: Rust 2nd loans 2 days 15 reviews 3 stars 8
--  OUTPUT: contains 202 FALSE length 4 pending 7
--  OUTPUT: first pending member 6
