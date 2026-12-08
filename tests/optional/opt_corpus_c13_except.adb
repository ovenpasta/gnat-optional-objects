--  Non-interference corpus (review6/corpus/src/c13_except.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Exception-heavy code: exceptions raised from inside calls that take
--  parts of optionals by reference (records, arrays, strings), from loops
--  over parts, from function calls in expressions that read parts, from
--  nested calls several levels deep; handled at various levels, after
--  which the structure is modified (released / replaced). All legitimate:
--  once the exception has left the call/loop, no reference is live.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C13_Except is

   Bad_Data : exception;

   type Vec is array (1 .. 5) of Integer;

   type Account is record
      Id      : Positive;
      Balance : Integer;
      Recent  : Vec := (others => 0);
      Memo    : String (1 .. 6) := "      ";
      Next    : null or Account;
   end record;

   subtype Accounts is null or Account;

   Bank : Accounts;
   Log  : Natural := 0;

   procedure Withdraw (Bal : in out Integer; Amount : Integer) is
   begin
      if Amount > Bal then
         raise Bad_Data with "insufficient";
      end if;
      Bal := Bal - Amount;
   end Withdraw;

   procedure Check_All (V : Vec) is
   begin
      for E of V loop
         if E < 0 then
            raise Bad_Data with "negative";
         end if;
      end loop;
   end Check_All;

   procedure Stamp (S : in out String; Ch : Character) is
   begin
      S (S'First) := Ch;
      if Ch = '!' then
         raise Constraint_Error;
      end if;
   end Stamp;

   procedure Deep (A : in out Account; N : Natural) is
   begin
      if N = 0 then
         Withdraw (A.Balance, 1_000_000);
      else
         Deep (A, N - 1);
      end if;
   end Deep;

   function Risky (A : Account) return Integer is
   begin
      if A.Balance < 0 then
         raise Bad_Data with "overdrawn";
      end if;
      return A.Balance;
   end Risky;

   procedure Open (Id : Positive; Bal : Integer) is
   begin
      Bank := Account'(Id => Id, Balance => Bal, Next => Bank, others => <>);
   end Open;

   function Count (A : Accounts) return Natural is
     (if A = null then 0 else 1 + Count (A.Next));

begin
   for I in 1 .. 4 loop
      Open (I, 100 * I);
   end loop;

   --  1. raise from a by-reference part, then release the whole structure
   begin
      Withdraw (Bank.Next.Balance, 5000);
   exception
      when Bad_Data =>
         Log := Log + 1;
         Bank.Next := Bank.Next.Next;
   end;
   Put_Line ("1:" & Count (Bank)'Image);

   --  2. raise from a loop over a part (array), then replace the owner
   Bank.Recent (3) := -1;
   begin
      for E of Bank.Recent loop
         if E < 0 then
            raise Bad_Data;
         end if;
         E := E + 1;
      end loop;
   exception
      when Bad_Data =>
         Bank := Bank.Next;
   end;
   Put_Line ("2:" & Bank.Id'Image & Count (Bank)'Image);

   --  3. raise from a call deep in a recursion with a part passed down
   begin
      Deep (Bank.Next, 10);
   exception
      when Bad_Data =>
         Bank.Next := null;
   end;
   Put_Line ("3:" & Count (Bank)'Image);

   --  4. raise inside a function used in an expression that reads parts
   Open (7, -5);
   declare
      Total : Integer := 0;
   begin
      Total := Risky (Bank.Next) + Risky (Bank);
      Put_Line ("unexpected" & Total'Image);
   exception
      when Bad_Data =>
         Bank := null;
   end;
   Put_Line ("4:" & Count (Bank)'Image);

   --  5. a string part of a record passed by reference, exception, release
   Open (8, 80);
   Open (9, 90);
   for Ch of String'("ab!") loop
      begin
         Stamp (Bank.Next.Memo, Ch);
      exception
         when Constraint_Error =>
            Bank.Next := null;
            exit;
      end;
   end loop;
   Put_Line ("5:" & Count (Bank)'Image & " " & Bank.Memo);

   --  6. the exception propagates through a subprogram whose handler
   --     releases the structure it was passed
   declare
      procedure Process (A : in out Accounts) is
      begin
         Check_All (A.Recent);
         Withdraw (A.Balance, 10_000);
      exception
         when Bad_Data =>
            A := null;
      end Process;
   begin
      Bank.Recent (1) := -3;
      Process (Bank);
      Put_Line ("6:" & Count (Bank)'Image);
   end;

   --  7. repeated: handler in a loop, structure rebuilt each iteration
   for Round in 1 .. 3 loop
      Open (Round, Round * 10);
      begin
         Check_All (Bank.Recent);
         Withdraw (Bank.Balance, 25);
         Put_Line ("7: ok" & Bank.Balance'Image);
      exception
         when Bad_Data =>
            Bank := Bank.Next;
            Put_Line ("7: dropped" & Count (Bank)'Image);
      end;
   end loop;

   --  8. exception from a nested declare block initialised from a part
   begin
      declare
         Snapshot : constant Vec := Bank.Recent;
         Amount   : constant Integer := Risky (Bank);
      begin
         if Snapshot (1) = 0 then
            raise Bad_Data;
         end if;
         Put_Line ("unexpected" & Amount'Image);
      end;
   exception
      when Bad_Data =>
         Bank := null;
   end;
   Put_Line ("8:" & Count (Bank)'Image & Log'Image);
end Opt_Corpus_C13_Except;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: 1: 3
--  OUTPUT: 2: 2 2
--  OUTPUT: 3: 1
--  OUTPUT: 4: 0
--  OUTPUT: 5: 1       
--  OUTPUT: 6: 0
--  OUTPUT: 7: dropped 0
--  OUTPUT: 7: dropped 0
--  OUTPUT: 7: ok 5
--  OUTPUT: 8: 0 1

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: 1: 3
--  OUTPUT: 2: 2 2
--  OUTPUT: 3: 1
--  OUTPUT: 4: 0
--  OUTPUT: 5: 1       
--  OUTPUT: 6: 0
--  OUTPUT: 7: dropped 0
--  OUTPUT: 7: dropped 0
--  OUTPUT: 7: ok 5
--  OUTPUT: 8: 0 1

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: 1: 3
--  OUTPUT: 2: 2 2
--  OUTPUT: 3: 1
--  OUTPUT: 4: 0
--  OUTPUT: 5: 1       
--  OUTPUT: 6: 0
--  OUTPUT: 7: dropped 0
--  OUTPUT: 7: dropped 0
--  OUTPUT: 7: ok 5
--  OUTPUT: 8: 0 1

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: 1: 3
--  OUTPUT: 2: 2 2
--  OUTPUT: 3: 1
--  OUTPUT: 4: 0
--  OUTPUT: 5: 1       
--  OUTPUT: 6: 0
--  OUTPUT: 7: dropped 0
--  OUTPUT: 7: dropped 0
--  OUTPUT: 7: ok 5
--  OUTPUT: 8: 0 1
