--  The optional wrapper has strict finalization (review2/a4): a record
--  whose only controlled parts are optional components is not a relaxed
--  type, so an access type designating it gets a finalization collection,
--  and the heap objects are finalized when the access type goes out of
--  scope, including the strictly controlled payloads they own. (The access
--  types have a Storage_Size, so their storage is released too.)

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with Ada.Unchecked_Deallocation;
with Opt_Payload; use Opt_Payload;

procedure Opt_Run_Strict is
   type Node is record
      Id : Integer := 0;
      X  : Counted;
   end record;
   subtype ON is null or Node;

   type Node_Access is access Node;
   type Peek is record
      P : Node_Access;
   end record;
   function To_ON is new Ada.Unchecked_Conversion (Peek, ON);
   procedure Free is new Ada.Unchecked_Deallocation (Node, Node_Access);

   procedure Set (X : in out ON; V : Node) is
      N : Node_Access := new Node'(V);
   begin
      X := To_ON ((P => N));
      Free (N);
   end Set;

   type R is record
      A : null or Node;
   end record;

   procedure Local is
      type RA is access R;
      for RA'Storage_Size use 1024;
      P : constant RA := new R;
   begin
      Set (P.A, (Id => 1, X => <>));
      Put_Line ("in Local: live" & Live'Image);
   end Local;

begin
   Local;
   Put_Line ("after Local: live" & Live'Image);
end Opt_Run_Strict;

--  TEST: run -gnatX0
--  WITH: support/opt_payload.ads support/opt_payload.adb
--  VALGRIND
--  OUTPUT: in Local: live 1
--  OUTPUT: after Local: live 0

--  The access type has a finalization collection
--  TEST: compile -gnatX0 -gnatG
--  WITH: support/opt_payload.ads
--  EXPECT: raFC : aliased
--  NOT-EXPECT: : error:
