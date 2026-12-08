--  Non-interference corpus (review6/corpus/src/c22_txn.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Transactions with rollback: a ledger (optional list of entries with an
--  optional memo) is updated functionally (X := Apply (X, T)) and
--  imperatively (procedures on parts); failures raise exceptions in the
--  middle of the update, inside calls that have parts of the ledger as
--  by-reference actuals and inside functions building the new value. The
--  handler restores a saved copy (replacing the optional that was being
--  referenced before the exception unwound the call).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C22_Txn is

   Rejected : exception;

   type Memo (L : Natural) is record
      Text : String (1 .. L);
   end record;

   type Entry_T is record
      Account : Positive;
      Amount  : Integer;
      Note    : null or Memo;
      Next    : null or Entry_T;
   end record;

   subtype Ledger is null or Entry_T;

   type Txn is record
      Account : Positive;
      Amount  : Integer;
   end record;
   type Txn_List is array (Positive range <>) of Txn;

   function Balance (L : Ledger; Acc : Positive) return Integer is
     (if L = null then 0
      else (if L.Account = Acc then L.Amount else 0) + Balance (L.Next, Acc));

   function Apply (L : Ledger; T : Txn) return Ledger is
   begin
      if Balance (L, T.Account) + T.Amount < 0 then
         raise Rejected with "overdraft on" & T.Account'Image;
      end if;
      return Entry_T'(Account => T.Account, Amount => T.Amount,
                      Note => null, Next => L);
   end Apply;

   function Apply_All (L : Ledger; Ts : Txn_List) return Ledger is
     (if Ts'Length = 0 then L
      else Apply_All (Apply (L, Ts (Ts'First)), Ts (Ts'First + 1 .. Ts'Last)));

   procedure Annotate (E : in out Entry_T; Text : String) is
   begin
      E.Note := Memo'(Text'Length, Text);
      if Text'Length > 10 then
         raise Rejected with "memo too long";
      end if;
   end Annotate;

   procedure Adjust_Amount (Amount : in out Integer; By : Integer) is
   begin
      Amount := Amount + By;
      if Amount < 0 then
         raise Rejected with "negative entry";
      end if;
   end Adjust_Amount;

   procedure Commit (L : in out Ledger; Ts : Txn_List) is
      Saved : constant Ledger := L;
   begin
      L := Apply_All (L, Ts);
      Put_Line ("  committed" & Ts'Length'Image);
   exception
      when Rejected =>
         L := Saved;
         Put_Line ("  rolled back");
   end Commit;

   procedure Commit_Imperative (L : in out Ledger; Ts : Txn_List) is
      Saved : constant Ledger := L;
   begin
      for T of Ts loop
         L := Apply (L, T);
         Annotate (L, "txn");
         Adjust_Amount (L.Amount, 0);
      end loop;
   exception
      when Rejected =>
         L := Saved;
         Put_Line ("  imperative rolled back");
   end Commit_Imperative;

   procedure Show (L : Ledger) is
      Cur : Ledger := L;
   begin
      Put (" ");
      while Cur /= null loop
         Put (Cur.Account'Image & ":" & Cur.Amount'Image
              & (if Cur.Note = null then "" else "(" & Cur.Note.Text & ")"));
         Cur := Cur.Next;
      end loop;
      New_Line;
   end Show;

   Books : Ledger;
begin
   Commit (Books, ((1, 100), (2, 50)));
   Commit (Books, ((1, -30), (2, -80), (1, 5)));
   Show (Books);
   Commit (Books, ((2, -50), (1, -75)));
   Show (Books);
   Commit_Imperative (Books, ((1, 10), (1, -500)));
   Show (Books);
   Commit_Imperative (Books, ((2, 1), (2, 2)));
   Show (Books);

   --  failure inside a call that has a part as actual, then replace that
   --  part and the whole ledger
   begin
      Annotate (Books.Next, "a very long memo");
   exception
      when E : Rejected =>
         Books.Next := Books.Next.Next;
   end;
   Show (Books);
   begin
      Adjust_Amount (Books.Next.Amount, -1000);
   exception
      when Rejected =>
         Books := Apply (Books.Next, (3, 1));
   end;
   Show (Books);
   declare
      Snapshot : constant Ledger := Books;
   begin
      Books := Apply (Books, (3, -2));
   exception
      when Rejected =>
         Books := Snapshot.Next;
   end;
   Show (Books);
   Put_Line ("balances:" & Balance (Books, 1)'Image & Balance (Books, 2)'Image
             & Balance (Books, 3)'Image);
   Books := null;
end Opt_Corpus_C22_Txn;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:   committed 2
--  OUTPUT:   rolled back
--  OUTPUT:   2: 50 1: 100
--  OUTPUT:   committed 2
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   imperative rolled back
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   2: 2(txn) 2: 1(txn) 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   2: 2(txn) 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   3: 1 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT: balances: 25 0 0

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:   committed 2
--  OUTPUT:   rolled back
--  OUTPUT:   2: 50 1: 100
--  OUTPUT:   committed 2
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   imperative rolled back
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   2: 2(txn) 2: 1(txn) 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   2: 2(txn) 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   3: 1 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT: balances: 25 0 0

--  TEST: run -gnatX0 -gnatp
--  OUTPUT:   committed 2
--  OUTPUT:   rolled back
--  OUTPUT:   2: 50 1: 100
--  OUTPUT:   committed 2
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   imperative rolled back
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   2: 2(txn) 2: 1(txn) 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   2: 2(txn) 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   3: 1 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT: balances: 25 0 0

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT:   committed 2
--  OUTPUT:   rolled back
--  OUTPUT:   2: 50 1: 100
--  OUTPUT:   committed 2
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   imperative rolled back
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   2: 2(txn) 2: 1(txn) 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   2: 2(txn) 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   3: 1 1:-75 2:-50 2: 50 1: 100
--  OUTPUT:   1:-75 2:-50 2: 50 1: 100
--  OUTPUT: balances: 25 0 0
