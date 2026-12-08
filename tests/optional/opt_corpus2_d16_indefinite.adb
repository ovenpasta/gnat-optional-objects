--  Corpus 2 (tools/review7/c/src/d16_indefinite.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Indefinite containers of discriminated records with optional parts:
--  a vector of Message (Len) records with a String (1 .. Len) body and an
--  optional chain of attachments, and an ordered map from user names
--  (String keys) to Mailbox records holding an optional thread tree.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Indefinite_Ordered_Maps;

procedure Opt_Corpus2_D16_Indefinite is

   type Attachment (Size : Natural) is record
      Name : String (1 .. Size);
      Next : null or Attachment;
   end record;

   type Message (Len : Natural) is record
      Id      : Positive;
      Body_T  : String (1 .. Len);
      Attach  : null or Attachment;
   end record;

   type Thread is record
      Msg_Id  : Positive;
      Replies : null or Thread;   --  first reply
      Sibling : null or Thread;   --  next reply of the same parent
   end record;

   type Mailbox is record
      Unread : Natural := 0;
      Root   : null or Thread;
   end record;

   package Msg_Vectors is new Ada.Containers.Indefinite_Vectors
     (Positive, Message);
   package Box_Maps is new Ada.Containers.Indefinite_Ordered_Maps
     (String, Mailbox);

   Msgs  : Msg_Vectors.Vector;
   Boxes : Box_Maps.Map;

   function Attach_Count (A : null or Attachment) return Natural is
     (if A = null then 0 else 1 + Attach_Count (A.Next));

   function Attach_Names (A : null or Attachment) return String is
     (if A = null then ""
      elsif A.Next = null then A.Name
      else A.Name & "," & Attach_Names (A.Next));

   function Make (Id : Positive; Text : String; Files : String) return Message
   is
      M     : Message := (Len => Text'Length, Id => Id, Body_T => Text,
                          Attach => null);
      Start : Positive := Files'First;
   begin
      for I in Files'Range loop
         if Files (I) = ' ' or else I = Files'Last then
            declare
               Last : constant Natural := (if Files (I) = ' ' then I - 1 else I);
            begin
               if Last >= Start then
                  M.Attach := Attachment'(Size => Last - Start + 1,
                                          Name => Files (Start .. Last),
                                          Next => M.Attach);
               end if;
            end;
            Start := I + 1;
         end if;
      end loop;
      return M;
   end Make;

   procedure Add_Reply (T : in out null or Thread; Parent, Id : Positive;
                        Done : in out Boolean) is
   begin
      if T = null or else Done then
         return;
      elsif T.Msg_Id = Parent then
         T.Replies := Thread'(Msg_Id => Id, Replies => null,
                              Sibling => T.Replies);
         Done := True;
      else
         Add_Reply (T.Replies, Parent, Id, Done);
         Add_Reply (T.Sibling, Parent, Id, Done);
      end if;
   end Add_Reply;

   function Thread_Size (T : null or Thread) return Natural is
     (if T = null then 0
      else 1 + Thread_Size (T.Replies) + Thread_Size (T.Sibling));

   function Depth (T : null or Thread) return Natural is
     (if T = null then 0
      else Natural'Max (1 + Depth (T.Replies), Depth (T.Sibling)));

   procedure Print_Thread (T : null or Thread; Indent : Natural) is
   begin
      if T /= null then
         Put_Line ((1 .. Indent => ' ') & "#" & T.Msg_Id'Image & ": "
                   & Msgs (T.Msg_Id).Body_T);
         Print_Thread (T.Replies, Indent + 2);
         Print_Thread (T.Sibling, Indent);
      end if;
   end Print_Thread;

   procedure Deliver (User : String; Parent : Natural; Id : Positive) is
      procedure Upd (K : String; B : in out Mailbox) is
         Done : Boolean := False;
      begin
         B.Unread := B.Unread + 1;
         if Parent = 0 then
            B.Root := Thread'(Msg_Id => Id, Replies => null, Sibling => B.Root);
         else
            Add_Reply (B.Root, Parent, Id, Done);
            if not Done then
               Put_Line ("orphan" & Id'Image & " for " & K);
            end if;
         end if;
      end Upd;
      C : Box_Maps.Cursor := Boxes.Find (User);
   begin
      if not Box_Maps.Has_Element (C) then
         Boxes.Insert (User, Mailbox'(others => <>));
         C := Boxes.Find (User);
      end if;
      Boxes.Update_Element (C, Upd'Access);
   end Deliver;

begin
   Msgs.Append (Make (1, "hello all", "a.txt b.pdf"));
   Msgs.Append (Make (2, "re: hello", ""));
   Msgs.Append (Make (3, "re: re: hello", "c.png"));
   Msgs.Append (Make (4, "lunch?", "menu.html map.jpg x"));
   Msgs.Append (Make (5, "yes", ""));
   Msgs.Append (Make (6, "re: hello again", "d"));

   for M of Msgs loop
      Put_Line (M.Id'Image & " [" & M.Body_T & "] len" & M.Len'Image
                & " att" & Attach_Count (M.Attach)'Image
                & " " & Attach_Names (M.Attach));
   end loop;

   Deliver ("bob", 0, 1);
   Deliver ("bob", 1, 2);
   Deliver ("bob", 2, 3);
   Deliver ("bob", 0, 4);
   Deliver ("bob", 4, 5);
   Deliver ("bob", 1, 6);
   Deliver ("alice", 0, 4);
   Deliver ("alice", 4, 5);
   Deliver ("alice", 9, 6);
   Deliver ("carol", 0, 1);

   for C in Boxes.Iterate loop
      declare
         B : constant Mailbox := Box_Maps.Element (C);
      begin
         Put_Line (Box_Maps.Key (C) & ": unread" & B.Unread'Image
                   & " size" & Thread_Size (B.Root)'Image
                   & " depth" & Depth (B.Root)'Image);
         Print_Thread (B.Root, 2);
      end;
   end loop;

   --  replace an element of the vector by a longer one (indefinite)
   Msgs.Replace_Element (2, Make (2, "re: hello (edited, longer)",
                                  Attach_Names (Msgs (1).Attach)));
   Put_Line ("edited: " & Msgs (2).Body_T & " att"
             & Attach_Count (Msgs (2).Attach)'Image);

   --  move bob's whole thread tree to dave and empty bob's box
   declare
      T : constant null or Thread := Boxes ("bob").Root;
   begin
      Boxes.Insert ("dave", Mailbox'(Unread => Thread_Size (T), Root => T));
      Boxes.Replace ("bob", Mailbox'(others => <>));
   end;
   Put_Line ("dave size" & Thread_Size (Boxes ("dave").Root)'Image
             & " bob size" & Thread_Size (Boxes ("bob").Root)'Image);

   --  delete messages with no attachments, scanning backwards
   for I in reverse Msgs.First_Index .. Msgs.Last_Index loop
      if Msgs (I).Attach = null then
         Msgs.Delete (I);
      end if;
   end loop;
   Put ("kept:");
   for M of Msgs loop
      Put (M.Id'Image);
   end loop;
   New_Line;
   Boxes.Clear;
   Msgs.Clear;
end Opt_Corpus2_D16_Indefinite;


--  TEST: run -gnatX0
--  VALGRIND
--  MEMCHECK: both indefinite payloads, discriminant-dependent sizes (uninitialised reads)
--  OUTPUT:  1 [hello all] len 9 att 2 b.pdf,a.txt
--  OUTPUT:  2 [re: hello] len 9 att 0 
--  OUTPUT:  3 [re: re: hello] len 13 att 1 c.png
--  OUTPUT:  4 [lunch?] len 6 att 3 x,map.jpg,menu.html
--  OUTPUT:  5 [yes] len 3 att 0 
--  OUTPUT:  6 [re: hello again] len 15 att 1 d
--  OUTPUT: orphan 6 for alice
--  OUTPUT: alice: unread 3 size 2 depth 2
--  OUTPUT:   # 4: lunch?
--  OUTPUT:     # 5: yes
--  OUTPUT: bob: unread 6 size 6 depth 3
--  OUTPUT:   # 4: lunch?
--  OUTPUT:     # 5: yes
--  OUTPUT:   # 1: hello all
--  OUTPUT:     # 6: re: hello again
--  OUTPUT:     # 2: re: hello
--  OUTPUT:       # 3: re: re: hello
--  OUTPUT: carol: unread 1 size 1 depth 1
--  OUTPUT:   # 1: hello all
--  OUTPUT: edited: re: hello (edited, longer) att 1
--  OUTPUT: dave size 6 bob size 0
--  OUTPUT: kept: 1 2 3 4 6

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  MEMCHECK: both indefinite payloads, discriminant-dependent sizes (uninitialised reads)
--  OUTPUT:  1 [hello all] len 9 att 2 b.pdf,a.txt
--  OUTPUT:  2 [re: hello] len 9 att 0 
--  OUTPUT:  3 [re: re: hello] len 13 att 1 c.png
--  OUTPUT:  4 [lunch?] len 6 att 3 x,map.jpg,menu.html
--  OUTPUT:  5 [yes] len 3 att 0 
--  OUTPUT:  6 [re: hello again] len 15 att 1 d
--  OUTPUT: orphan 6 for alice
--  OUTPUT: alice: unread 3 size 2 depth 2
--  OUTPUT:   # 4: lunch?
--  OUTPUT:     # 5: yes
--  OUTPUT: bob: unread 6 size 6 depth 3
--  OUTPUT:   # 4: lunch?
--  OUTPUT:     # 5: yes
--  OUTPUT:   # 1: hello all
--  OUTPUT:     # 6: re: hello again
--  OUTPUT:     # 2: re: hello
--  OUTPUT:       # 3: re: re: hello
--  OUTPUT: carol: unread 1 size 1 depth 1
--  OUTPUT:   # 1: hello all
--  OUTPUT: edited: re: hello (edited, longer) att 1
--  OUTPUT: dave size 6 bob size 0
--  OUTPUT: kept: 1 2 3 4 6

--  TEST: run -gnatX0 -gnatp
--  OUTPUT:  1 [hello all] len 9 att 2 b.pdf,a.txt
--  OUTPUT:  2 [re: hello] len 9 att 0 
--  OUTPUT:  3 [re: re: hello] len 13 att 1 c.png
--  OUTPUT:  4 [lunch?] len 6 att 3 x,map.jpg,menu.html
--  OUTPUT:  5 [yes] len 3 att 0 
--  OUTPUT:  6 [re: hello again] len 15 att 1 d
--  OUTPUT: orphan 6 for alice
--  OUTPUT: alice: unread 3 size 2 depth 2
--  OUTPUT:   # 4: lunch?
--  OUTPUT:     # 5: yes
--  OUTPUT: bob: unread 6 size 6 depth 3
--  OUTPUT:   # 4: lunch?
--  OUTPUT:     # 5: yes
--  OUTPUT:   # 1: hello all
--  OUTPUT:     # 6: re: hello again
--  OUTPUT:     # 2: re: hello
--  OUTPUT:       # 3: re: re: hello
--  OUTPUT: carol: unread 1 size 1 depth 1
--  OUTPUT:   # 1: hello all
--  OUTPUT: edited: re: hello (edited, longer) att 1
--  OUTPUT: dave size 6 bob size 0
--  OUTPUT: kept: 1 2 3 4 6

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT:  1 [hello all] len 9 att 2 b.pdf,a.txt
--  OUTPUT:  2 [re: hello] len 9 att 0 
--  OUTPUT:  3 [re: re: hello] len 13 att 1 c.png
--  OUTPUT:  4 [lunch?] len 6 att 3 x,map.jpg,menu.html
--  OUTPUT:  5 [yes] len 3 att 0 
--  OUTPUT:  6 [re: hello again] len 15 att 1 d
--  OUTPUT: orphan 6 for alice
--  OUTPUT: alice: unread 3 size 2 depth 2
--  OUTPUT:   # 4: lunch?
--  OUTPUT:     # 5: yes
--  OUTPUT: bob: unread 6 size 6 depth 3
--  OUTPUT:   # 4: lunch?
--  OUTPUT:     # 5: yes
--  OUTPUT:   # 1: hello all
--  OUTPUT:     # 6: re: hello again
--  OUTPUT:     # 2: re: hello
--  OUTPUT:       # 3: re: re: hello
--  OUTPUT: carol: unread 1 size 1 depth 1
--  OUTPUT:   # 1: hello all
--  OUTPUT: edited: re: hello (edited, longer) att 1
--  OUTPUT: dave size 6 bob size 0
--  OUTPUT: kept: 1 2 3 4 6
