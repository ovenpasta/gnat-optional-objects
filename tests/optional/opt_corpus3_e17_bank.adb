--  Review 8 corpus program (tools/review8/c/src/e17_bank.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  A small bank: an array of accounts, each with an optional overdraft
--  facility and a transaction log (optional list, newest first).
--  Deposits, withdrawals (using the overdraft if present), transfers
--  between accounts of the array, monthly interest, statement printing,
--  closing an account (log archived into a separate list), audit.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E17_Bank is

   type Money is delta 0.01 digits 12;

   type Op_Kind is (Open, Deposit, Withdraw, Xfer_In, Xfer_Out, Interest, Fee);

   type Txn is record
      Seq    : Positive;
      Op     : Op_Kind;
      Amount : Money;
      Peer   : Natural := 0;
      Next   : null or Txn;
   end record;

   subtype Log is null or Txn;

   type Overdraft is record
      Limit : Money;
      Rate  : Money;     --  monthly rate on negative balance, in percent
      Used_Months : Natural := 0;
   end record;

   type Account is record
      Id      : Natural := 0;
      Owner   : String (1 .. 6) := (others => ' ');
      Balance : Money := 0.0;
      Active  : Boolean := False;
      OD      : null or Overdraft;
      History : Log;
   end record;

   type Account_Array is array (1 .. 6) of Account;

   Bank      : Account_Array;
   Seq       : Natural := 0;
   Archive   : Log;
   Rejected  : Natural := 0;

   Insufficient_Funds : exception;

   procedure Record_Txn (H : in out Log; Op : Op_Kind; Amount : Money; Peer : Natural := 0) is
   begin
      Seq := Seq + 1;
      H := Txn'(Seq => Seq, Op => Op, Amount => Amount, Peer => Peer, Next => H);
   end Record_Txn;

   function Available (A : Account) return Money is
     (if A.OD = null then A.Balance else A.Balance + A.OD.Limit);

   procedure Open_Account (Id : Positive; Owner : String; Initial : Money) is
   begin
      Bank (Id) := (Id => Id, Owner => Owner, Balance => Initial,
                    Active => True, OD => null, History => null);
      Record_Txn (Bank (Id).History, Open, Initial);
   end Open_Account;

   procedure Grant_Overdraft (A : in out Account; Limit, Rate : Money) is
   begin
      A.OD := Overdraft'(Limit => Limit, Rate => Rate, Used_Months => 0);
   end Grant_Overdraft;

   procedure Deposit (A : in out Account; Amount : Money) is
   begin
      A.Balance := A.Balance + Amount;
      Record_Txn (A.History, Deposit, Amount);
   end Deposit;

   procedure Withdraw (A : in out Account; Amount : Money) is
   begin
      if Amount > Available (A) then
         raise Insufficient_Funds;
      end if;
      A.Balance := A.Balance - Amount;
      Record_Txn (A.History, Withdraw, Amount);
   end Withdraw;

   procedure Transfer (From, To : Positive; Amount : Money) is
   begin
      if not Bank (From).Active or else not Bank (To).Active then
         Put_Line ("  transfer" & From'Image & " ->" & To'Image & " refused: inactive");
         Rejected := Rejected + 1;
         return;
      end if;
      if Amount > Available (Bank (From)) then
         Put_Line ("  transfer" & From'Image & " ->" & To'Image & " refused: funds");
         Rejected := Rejected + 1;
         return;
      end if;
      Bank (From).Balance := Bank (From).Balance - Amount;
      Record_Txn (Bank (From).History, Xfer_Out, Amount, To);
      Bank (To).Balance := Bank (To).Balance + Amount;
      Record_Txn (Bank (To).History, Xfer_In, Amount, From);
   end Transfer;

   procedure Month_End (A : in out Account) is
   begin
      if not A.Active then
         return;
      end if;
      if A.Balance < 0.0 and then A.OD /= null then
         declare
            Charge : constant Money := Money (A.Balance * A.OD.Rate) / (-100);
         begin
            A.Balance := A.Balance - Charge;
            A.OD.Used_Months := A.OD.Used_Months + 1;
            Record_Txn (A.History, Fee, Charge);
         end;
      elsif A.Balance > 0.0 then
         declare
            Credit : constant Money := A.Balance / 200;
         begin
            A.Balance := A.Balance + Credit;
            Record_Txn (A.History, Interest, Credit);
         end;
      end if;
      --  overdraft withdrawn after three months of use
      if A.OD /= null and then A.OD.Used_Months >= 3 and then A.Balance >= 0.0 then
         A.OD := null;
         Put_Line ("  overdraft of" & A.Id'Image & " withdrawn");
      end if;
   end Month_End;

   function Count (H : Log) return Natural is
     (if H = null then 0 else 1 + Count (H.Next));

   function Sum (H : Log; Op : Op_Kind) return Money is
      Total : Money := 0.0;
      Cur   : Log := H;
   begin
      while Cur /= null loop
         if Cur.Op = Op then
            Total := Total + Cur.Amount;
         end if;
         Cur := Cur.Next;
      end loop;
      return Total;
   end Sum;

   --  replays the log oldest first and recomputes the balance

   function Replay (H : Log) return Money is
     (if H = null then 0.0
      else Replay (H.Next)
           + (case H.Op is
                when Open | Deposit | Xfer_In | Interest => H.Amount,
                when Withdraw | Xfer_Out | Fee => -H.Amount));

   procedure Statement (A : Account) is
      procedure Lines (H : Log) is
      begin
         if H /= null then
            Lines (H.Next);   --  oldest first
            Put ("    #" & H.Seq'Image & " " & H.Op'Image & H.Amount'Image);
            if H.Peer /= 0 then
               Put (" peer" & H.Peer'Image);
            end if;
            New_Line;
         end if;
      end Lines;
   begin
      Put_Line ("  account" & A.Id'Image & " " & A.Owner & " balance" & A.Balance'Image
                & (if A.OD /= null then " od" & A.OD.Limit'Image else " no-od"));
      Lines (A.History);
   end Statement;

   procedure Close (Id : Positive) is
      Cur : Log := Bank (Id).History;
   begin
      while Cur /= null loop
         Archive := Txn'(Seq => Cur.Seq, Op => Cur.Op, Amount => Cur.Amount,
                         Peer => Id, Next => Archive);
         Cur := Cur.Next;
      end loop;
      Bank (Id).History := null;
      Bank (Id).OD := null;
      Bank (Id).Active := False;
      Put_Line ("  closed" & Id'Image & " archived" & Count (Archive)'Image);
   end Close;

   procedure Audit is
      Total : Money := 0.0;
      Ok    : Boolean := True;
   begin
      for A of Bank loop
         if A.Active then
            Total := Total + A.Balance;
            if Replay (A.History) /= A.Balance then
               Ok := False;
               Put_Line ("  audit mismatch on" & A.Id'Image);
            end if;
         end if;
      end loop;
      Put_Line ("audit total" & Total'Image & " consistent " & Ok'Image);
   end Audit;

begin
   Open_Account (1, "alice ", 500.00);
   Open_Account (2, "bob   ", 120.00);
   Open_Account (3, "carol ", 0.00);
   Open_Account (4, "dave  ", 1000.00);
   Grant_Overdraft (Bank (2), 200.00, 1.50);
   Grant_Overdraft (Bank (3), 50.00, 2.00);

   Deposit (Bank (1), 250.00);
   Withdraw (Bank (2), 250.00);
   begin
      Withdraw (Bank (3), 80.00);
   exception
      when Insufficient_Funds =>
         Put_Line ("  carol: insufficient funds");
   end;
   Transfer (4, 3, 300.00);
   Transfer (1, 2, 75.50);
   Transfer (2, 5, 10.00);
   Transfer (3, 1, 400.00);

   for M in 1 .. 4 loop
      Put_Line ("month" & M'Image);
      for I in Bank'Range loop
         Month_End (Bank (I));
      end loop;
      if M = 2 then
         Deposit (Bank (2), 100.00);
      end if;
   end loop;

   for I in 1 .. 4 loop
      Statement (Bank (I));
   end loop;
   Audit;

   --  swap two accounts' positions (whole record swap through a temporary)
   declare
      Tmp : constant Account := Bank (1);
   begin
      Bank (1) := Bank (4);
      Bank (4) := Tmp;
   end;
   Put_Line ("after swap: slot 1 owner " & Bank (1).Owner & " log" & Count (Bank (1).History)'Image);

   Close (3);
   Transfer (3, 1, 1.00);
   Audit;
   Put_Line ("deposits total" & Sum (Bank (1).History, Deposit)'Image
             & " archive opens" & Sum (Archive, Open)'Image
             & " rejected" & Rejected'Image);
end Opt_Corpus3_E17_Bank;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT:   carol: insufficient funds
--  OUTPUT:   transfer 2 -> 5 refused: inactive
--  OUTPUT:   transfer 3 -> 1 refused: funds
--  OUTPUT: month 1
--  OUTPUT: month 2
--  OUTPUT: month 3
--  OUTPUT: month 4
--  OUTPUT:   account 1 alice  balance 688.07 no-od
--  OUTPUT:     # 1 OPEN 500.00
--  OUTPUT:     # 5 DEPOSIT 250.00
--  OUTPUT:     # 9 XFER_OUT 75.50 peer 2
--  OUTPUT:     # 11 INTEREST 3.37
--  OUTPUT:     # 15 INTEREST 3.38
--  OUTPUT:     # 20 INTEREST 3.40
--  OUTPUT:     # 24 INTEREST 3.42
--  OUTPUT:   account 2 bob    balance 44.30 od 200.00
--  OUTPUT:     # 2 OPEN 120.00
--  OUTPUT:     # 6 WITHDRAW 250.00
--  OUTPUT:     # 10 XFER_IN 75.50 peer 1
--  OUTPUT:     # 12 FEE 0.81
--  OUTPUT:     # 16 FEE 0.82
--  OUTPUT:     # 19 DEPOSIT 100.00
--  OUTPUT:     # 21 INTEREST 0.21
--  OUTPUT:     # 25 INTEREST 0.22
--  OUTPUT:   account 3 carol  balance 306.03 od 50.00
--  OUTPUT:     # 3 OPEN 0.00
--  OUTPUT:     # 8 XFER_IN 300.00 peer 4
--  OUTPUT:     # 13 INTEREST 1.50
--  OUTPUT:     # 17 INTEREST 1.50
--  OUTPUT:     # 22 INTEREST 1.51
--  OUTPUT:     # 26 INTEREST 1.52
--  OUTPUT:   account 4 dave   balance 714.09 no-od
--  OUTPUT:     # 4 OPEN 1000.00
--  OUTPUT:     # 7 XFER_OUT 300.00 peer 3
--  OUTPUT:     # 14 INTEREST 3.50
--  OUTPUT:     # 18 INTEREST 3.51
--  OUTPUT:     # 23 INTEREST 3.53
--  OUTPUT:     # 27 INTEREST 3.55
--  OUTPUT: audit total 1752.49 consistent TRUE
--  OUTPUT: after swap: slot 1 owner dave   log 6
--  OUTPUT:   closed 3 archived 6
--  OUTPUT:   transfer 3 -> 1 refused: inactive
--  OUTPUT: audit total 1446.46 consistent TRUE
--  OUTPUT: deposits total 0.00 archive opens 0.00 rejected 3

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT:   carol: insufficient funds
--  OUTPUT:   transfer 2 -> 5 refused: inactive
--  OUTPUT:   transfer 3 -> 1 refused: funds
--  OUTPUT: month 1
--  OUTPUT: month 2
--  OUTPUT: month 3
--  OUTPUT: month 4
--  OUTPUT:   account 1 alice  balance 688.07 no-od
--  OUTPUT:     # 1 OPEN 500.00
--  OUTPUT:     # 5 DEPOSIT 250.00
--  OUTPUT:     # 9 XFER_OUT 75.50 peer 2
--  OUTPUT:     # 11 INTEREST 3.37
--  OUTPUT:     # 15 INTEREST 3.38
--  OUTPUT:     # 20 INTEREST 3.40
--  OUTPUT:     # 24 INTEREST 3.42
--  OUTPUT:   account 2 bob    balance 44.30 od 200.00
--  OUTPUT:     # 2 OPEN 120.00
--  OUTPUT:     # 6 WITHDRAW 250.00
--  OUTPUT:     # 10 XFER_IN 75.50 peer 1
--  OUTPUT:     # 12 FEE 0.81
--  OUTPUT:     # 16 FEE 0.82
--  OUTPUT:     # 19 DEPOSIT 100.00
--  OUTPUT:     # 21 INTEREST 0.21
--  OUTPUT:     # 25 INTEREST 0.22
--  OUTPUT:   account 3 carol  balance 306.03 od 50.00
--  OUTPUT:     # 3 OPEN 0.00
--  OUTPUT:     # 8 XFER_IN 300.00 peer 4
--  OUTPUT:     # 13 INTEREST 1.50
--  OUTPUT:     # 17 INTEREST 1.50
--  OUTPUT:     # 22 INTEREST 1.51
--  OUTPUT:     # 26 INTEREST 1.52
--  OUTPUT:   account 4 dave   balance 714.09 no-od
--  OUTPUT:     # 4 OPEN 1000.00
--  OUTPUT:     # 7 XFER_OUT 300.00 peer 3
--  OUTPUT:     # 14 INTEREST 3.50
--  OUTPUT:     # 18 INTEREST 3.51
--  OUTPUT:     # 23 INTEREST 3.53
--  OUTPUT:     # 27 INTEREST 3.55
--  OUTPUT: audit total 1752.49 consistent TRUE
--  OUTPUT: after swap: slot 1 owner dave   log 6
--  OUTPUT:   closed 3 archived 6
--  OUTPUT:   transfer 3 -> 1 refused: inactive
--  OUTPUT: audit total 1446.46 consistent TRUE
--  OUTPUT: deposits total 0.00 archive opens 0.00 rejected 3
