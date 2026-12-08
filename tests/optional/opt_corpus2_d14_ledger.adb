--  Corpus 2 (tools/review7/c/src/d14_ledger.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Bank ledger with Ada.Containers: an Ordered_Map from account number to
--  account records (optional transaction history list, optional overdraft
--  facility part), a Vector of pending transfers with optional memo parts,
--  processing with Update_Element / Reference / for-of loops that modify
--  the optional parts of elements in place, Ordered_Sets of flagged
--  accounts, and a reverse-iteration report.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Ordered_Maps;
with Ada.Containers.Vectors;
with Ada.Containers.Ordered_Sets;

procedure Opt_Corpus2_D14_Ledger is

   type Txn is record
      Amount : Integer;
      Serial : Positive;
      Next   : null or Txn;
   end record;
   subtype History is null or Txn;

   type Overdraft is record
      Limit : Natural;
      Used  : Natural := 0;
   end record;

   type Account is record
      Owner   : String (1 .. 5);
      Balance : Integer := 0;
      Hist    : History;
      OD      : null or Overdraft;
   end record;

   package Account_Maps is new Ada.Containers.Ordered_Maps (Positive, Account);
   use Account_Maps;

   type Memo is record
      Text : String (1 .. 8);
   end record;

   type Transfer is record
      From, To : Positive;
      Amount   : Positive;
      Note     : null or Memo;
   end record;

   package Transfer_Vectors is new Ada.Containers.Vectors (Positive, Transfer);
   use Transfer_Vectors;

   package Id_Sets is new Ada.Containers.Ordered_Sets (Positive);

   Accounts : Map;
   Pending  : Vector;
   Flagged  : Id_Sets.Set;
   Serial   : Positive := 1;

   function Length (H : History) return Natural is
     (if H = null then 0 else 1 + Length (H.Next));

   function Sum (H : History) return Integer is
     (if H = null then 0 else H.Amount + Sum (H.Next));

   procedure Record_Txn (A : in out Account; Amount : Integer) is
   begin
      A.Hist := Txn'(Amount, Serial, A.Hist);
      Serial := Serial + 1;
      A.Balance := A.Balance + Amount;
      if A.Balance < 0 and then A.OD /= null then
         A.OD.Used := -A.Balance;
      elsif A.OD /= null then
         A.OD.Used := 0;
      end if;
   end Record_Txn;

   function Can_Pay (A : Account; Amount : Positive) return Boolean is
     (A.Balance >= Amount
      or else (A.OD /= null and then A.Balance + A.OD.Limit >= Amount));

   procedure Open (Id : Positive; Owner : String; Deposit : Natural;
                   OD_Limit : Natural := 0) is
      A : Account := (Owner => Owner, others => <>);
   begin
      if OD_Limit > 0 then
         A.OD := Overdraft'(Limit => OD_Limit, Used => 0);
      end if;
      Record_Txn (A, Deposit);
      Accounts.Insert (Id, A);
   end Open;

   procedure Process (T : Transfer; Ok : out Boolean) is
      procedure Debit (K : Positive; A : in out Account) is
         pragma Unreferenced (K);
      begin
         Record_Txn (A, -T.Amount);
      end Debit;
      procedure Credit (K : Positive; A : in out Account) is
         pragma Unreferenced (K);
      begin
         Record_Txn (A, T.Amount);
      end Credit;
      CF : constant Account_Maps.Cursor := Accounts.Find (T.From);
      CT : constant Account_Maps.Cursor := Accounts.Find (T.To);
   begin
      Ok := Has_Element (CF) and then Has_Element (CT)
        and then Can_Pay (Element (CF), T.Amount);
      if Ok then
         Accounts.Update_Element (CF, Debit'Access);
         Accounts.Update_Element (CT, Credit'Access);
      end if;
   end Process;

   procedure Truncate (H : in out History; Keep : Natural) is
   begin
      if H = null then
         return;
      elsif Keep = 0 then
         H := null;
      else
         Truncate (H.Next, Keep - 1);
      end if;
   end Truncate;

   Ok : Boolean;
   Rejected : Natural := 0;
begin
   Open (101, "alice", 500);
   Open (102, "bob  ", 50, OD_Limit => 200);
   Open (103, "carol", 1200);
   Open (104, "dave ", 0, OD_Limit => 100);
   Open (105, "erin ", 75);

   for I in 1 .. 30 loop
      Pending.Append
        (Transfer'(From   => 101 + (I * 3) mod 5,
                   To     => 101 + (I * 7 + 1) mod 5,
                   Amount => 10 + (I * 37) mod 150,
                   Note   => (if I mod 4 = 0 then Memo'(Text => "rent " & I'Image (2 .. I'Image'Last) & (1 .. 3 - I'Image'Length + 1 => ' ')) else null)));
   end loop;
   --  self transfers are dropped, notes are upper-cased in place
   for T of Pending loop
      if T.Note /= null then
         T.Note.Text (1 .. 4) := "RENT";
      end if;
   end loop;
   for I in reverse Pending.First_Index .. Pending.Last_Index loop
      if Pending (I).From = Pending (I).To then
         Pending.Delete (I);
      end if;
   end loop;
   Put_Line ("pending" & Pending.Length'Image);

   for T of Pending loop
      Process (T, Ok);
      if not Ok then
         Rejected := Rejected + 1;
         Flagged.Include (T.From);
      end if;
   end loop;
   Put_Line ("rejected" & Rejected'Image);

   for C in Accounts.Iterate loop
      declare
         A : Account renames Accounts (C);
      begin
         Put_Line (Key (C)'Image & " " & A.Owner & " bal" & A.Balance'Image
                   & " txns" & Length (A.Hist)'Image
                   & " consistent " & Boolean'Image (Sum (A.Hist) = A.Balance)
                   & (if A.OD /= null then " od used" & A.OD.Used'Image else ""));
      end;
   end loop;

   --  archive: keep only 3 most recent transactions, through Reference
   for C in Accounts.Iterate loop
      Truncate (Accounts.Reference (C).Hist, 3);
   end loop;
   for A of Accounts loop
      if A.OD /= null and then A.OD.Used = 0 then
         A.OD := null;             --  close unused facilities
      end if;
   end loop;

   Put ("flagged:");
   for Id of Flagged loop
      Put (Id'Image);
   end loop;
   New_Line;
   declare
      C : Account_Maps.Cursor := Accounts.Last;
   begin
      while Has_Element (C) loop
         Put_Line (Key (C)'Image & " last txns" & Length (Element (C).Hist)'Image
                   & " recent sum" & Sum (Element (C).Hist)'Image
                   & " od " & Boolean'Image (Element (C).OD /= null));
         Previous (C);
      end loop;
   end;
   declare
      Snapshot : constant Map := Accounts;
   begin
      Accounts.Delete (103);
      Accounts.Replace (101, Snapshot (103));
      Put_Line ("after replace:" & Accounts.Length'Image & " "
                & Accounts (101).Owner & " snapshot " & Snapshot (101).Owner);
   end;
   Pending.Clear;
   Accounts.Clear;
end Opt_Corpus2_D14_Ledger;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: pending 24
--  OUTPUT: rejected 1
--  OUTPUT:  101 alice bal 584 txns 13 consistent TRUE
--  OUTPUT:  102 bob   bal-34 txns 13 consistent TRUE od used 34
--  OUTPUT:  103 carol bal 1157 txns 12 consistent TRUE
--  OUTPUT:  104 dave  bal 0 txns 1 consistent TRUE od used 0
--  OUTPUT:  105 erin  bal 118 txns 12 consistent TRUE
--  OUTPUT: flagged: 105
--  OUTPUT:  105 last txns 3 recent sum 35 od FALSE
--  OUTPUT:  104 last txns 1 recent sum 0 od FALSE
--  OUTPUT:  103 last txns 3 recent sum-35 od FALSE
--  OUTPUT:  102 last txns 3 recent sum-4 od TRUE
--  OUTPUT:  101 last txns 3 recent sum 4 od FALSE
--  OUTPUT: after replace: 4 carol snapshot alice

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: pending 24
--  OUTPUT: rejected 1
--  OUTPUT:  101 alice bal 584 txns 13 consistent TRUE
--  OUTPUT:  102 bob   bal-34 txns 13 consistent TRUE od used 34
--  OUTPUT:  103 carol bal 1157 txns 12 consistent TRUE
--  OUTPUT:  104 dave  bal 0 txns 1 consistent TRUE od used 0
--  OUTPUT:  105 erin  bal 118 txns 12 consistent TRUE
--  OUTPUT: flagged: 105
--  OUTPUT:  105 last txns 3 recent sum 35 od FALSE
--  OUTPUT:  104 last txns 1 recent sum 0 od FALSE
--  OUTPUT:  103 last txns 3 recent sum-35 od FALSE
--  OUTPUT:  102 last txns 3 recent sum-4 od TRUE
--  OUTPUT:  101 last txns 3 recent sum 4 od FALSE
--  OUTPUT: after replace: 4 carol snapshot alice

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: pending 24
--  OUTPUT: rejected 1
--  OUTPUT:  101 alice bal 584 txns 13 consistent TRUE
--  OUTPUT:  102 bob   bal-34 txns 13 consistent TRUE od used 34
--  OUTPUT:  103 carol bal 1157 txns 12 consistent TRUE
--  OUTPUT:  104 dave  bal 0 txns 1 consistent TRUE od used 0
--  OUTPUT:  105 erin  bal 118 txns 12 consistent TRUE
--  OUTPUT: flagged: 105
--  OUTPUT:  105 last txns 3 recent sum 35 od FALSE
--  OUTPUT:  104 last txns 1 recent sum 0 od FALSE
--  OUTPUT:  103 last txns 3 recent sum-35 od FALSE
--  OUTPUT:  102 last txns 3 recent sum-4 od TRUE
--  OUTPUT:  101 last txns 3 recent sum 4 od FALSE
--  OUTPUT: after replace: 4 carol snapshot alice

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: pending 24
--  OUTPUT: rejected 1
--  OUTPUT:  101 alice bal 584 txns 13 consistent TRUE
--  OUTPUT:  102 bob   bal-34 txns 13 consistent TRUE od used 34
--  OUTPUT:  103 carol bal 1157 txns 12 consistent TRUE
--  OUTPUT:  104 dave  bal 0 txns 1 consistent TRUE od used 0
--  OUTPUT:  105 erin  bal 118 txns 12 consistent TRUE
--  OUTPUT: flagged: 105
--  OUTPUT:  105 last txns 3 recent sum 35 od FALSE
--  OUTPUT:  104 last txns 1 recent sum 0 od FALSE
--  OUTPUT:  103 last txns 3 recent sum-35 od FALSE
--  OUTPUT:  102 last txns 3 recent sum-4 od TRUE
--  OUTPUT:  101 last txns 3 recent sum 4 od FALSE
--  OUTPUT: after replace: 4 carol snapshot alice
