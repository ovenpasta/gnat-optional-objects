--  Review 8 corpus program (tools/review8/c/src/e18_filesys.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  In-memory file system: a directory tree in first-child / next-sibling
--  form. mkdir -p, touch with sizes, rm -r, mv of a subtree between
--  parents, cp -r, du, find by suffix, tree listing, path lookup.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Fixed; use Ada.Strings.Fixed;

procedure Opt_Corpus3_E18_Filesys is

   Max_Name : constant := 12;

   type Kind is (Dir, File);

   type Entry_Node is record
      Name    : String (1 .. Max_Name) := (others => ' ');
      Len     : Natural := 0;
      K       : Kind := Dir;
      Size    : Natural := 0;
      Child   : null or Entry_Node;   --  first child (directories)
      Sibling : null or Entry_Node;   --  next entry in the same directory
   end record;

   subtype Tree is null or Entry_Node;

   function Make (Name : String; K : Kind; Size : Natural := 0) return Entry_Node is
      E : Entry_Node;
   begin
      E.Name (1 .. Name'Length) := Name;
      E.Len := Name'Length;
      E.K := K;
      E.Size := Size;
      return E;
   end Make;

   function Name_Of (E : Entry_Node) return String is (E.Name (1 .. E.Len));

   Root : Tree := Make ("/", Dir);

   --  path helpers: "a/b/c" -> first component and rest

   function First_Part (P : String) return String is
      I : constant Natural := Index (P, "/");
   begin
      return (if I = 0 then P else P (P'First .. I - 1));
   end First_Part;

   function Rest_Part (P : String) return String is
      I : constant Natural := Index (P, "/");
   begin
      return (if I = 0 then "" else P (I + 1 .. P'Last));
   end Rest_Part;

   --  insert E into the sibling list L keeping names sorted

   procedure Insert_Sorted (L : in out Tree; E : Entry_Node) is
   begin
      if L = null or else Name_Of (E) < Name_Of (L) then
         declare
            N : Entry_Node := E;
         begin
            N.Sibling := L;
            L := N;
         end;
      else
         Insert_Sorted (L.Sibling, E);
      end if;
   end Insert_Sorted;

   function Has (L : Tree; Name : String) return Boolean is
     (L /= null and then (Name_Of (L) = Name or else Has (L.Sibling, Name)));

   --  create every missing directory along P inside the directory D

   procedure Mkdir_P (D : in out Entry_Node; P : String) is
      Head : constant String := First_Part (P);
      Rest : constant String := Rest_Part (P);
      procedure Descend (L : in out Tree) is
      begin
         if Name_Of (L) = Head then
            if Rest /= "" then
               Mkdir_P (L, Rest);
            end if;
         else
            Descend (L.Sibling);
         end if;
      end Descend;
   begin
      if Head = "" then
         return;
      end if;
      if not Has (D.Child, Head) then
         Insert_Sorted (D.Child, Make (Head, Dir));
      end if;
      Descend (D.Child);
   end Mkdir_P;

   procedure Touch (D : in out Entry_Node; P : String; Size : Natural) is
      Head : constant String := First_Part (P);
      Rest : constant String := Rest_Part (P);
      Cur  : Tree;
   begin
      if Rest = "" then
         if not Has (D.Child, Head) then
            Insert_Sorted (D.Child, Make (Head, File, Size));
         end if;
         return;
      end if;
      Mkdir_P (D, Head);
      declare
         procedure Descend (L : in out Tree) is
         begin
            if Name_Of (L) = Head then
               Touch (L, Rest, Size);
            else
               Descend (L.Sibling);
            end if;
         end Descend;
      begin
         Descend (D.Child);
      end;
      Cur := null;
   end Touch;

   --  find the subtree at path P (copy), null if missing

   function Lookup (D : Entry_Node; P : String) return Tree is
      Head : constant String := First_Part (P);
      Rest : constant String := Rest_Part (P);
      Cur  : Tree := D.Child;
   begin
      while Cur /= null loop
         if Name_Of (Cur) = Head then
            if Rest = "" then
               declare
                  R : Entry_Node := Cur;
               begin
                  R.Sibling := null;
                  return R;
               end;
            else
               return Lookup (Cur, Rest);
            end if;
         end if;
         Cur := Cur.Sibling;
      end loop;
      return null;
   end Lookup;

   --  remove the entry at path P; returns the removed subtree

   procedure Remove (D : in out Entry_Node; P : String; Removed : out Tree) is
      Head : constant String := First_Part (P);
      Rest : constant String := Rest_Part (P);
      procedure From_List (L : in out Tree) is
      begin
         if L = null then
            Removed := null;
         elsif Name_Of (L) = Head then
            if Rest = "" then
               Removed := L;
               Removed.Sibling := null;
               L := L.Sibling;
            else
               Remove (L, Rest, Removed);
            end if;
         else
            From_List (L.Sibling);
         end if;
      end From_List;
   begin
      From_List (D.Child);
   end Remove;

   procedure Rm_R (P : String) is
      Gone : Tree;
   begin
      Remove (Root, P, Gone);
      Put_Line ("rm -r " & P & (if Gone = null then " (missing)" else ""));
   end Rm_R;

   procedure Attach (D : in out Entry_Node; P : String; E : Entry_Node) is
      Head : constant String := First_Part (P);
      Rest : constant String := Rest_Part (P);
      procedure Descend (L : in out Tree) is
      begin
         if L = null then
            raise Constraint_Error with "no such directory";
         elsif Name_Of (L) = Head then
            if Rest = "" then
               Insert_Sorted (L.Child, E);
            else
               Attach (L, Rest, E);
            end if;
         else
            Descend (L.Sibling);
         end if;
      end Descend;
   begin
      if P = "" then
         Insert_Sorted (D.Child, E);
      else
         Descend (D.Child);
      end if;
   end Attach;

   procedure Mv (From, To_Dir : String) is
      Moved : Tree;
   begin
      Remove (Root, From, Moved);
      if Moved /= null then
         Attach (Root, To_Dir, Moved);
         Put_Line ("mv " & From & " -> " & To_Dir);
      end if;
   end Mv;

   procedure Cp_R (From, To_Dir : String) is
      Src : constant Tree := Lookup (Root, From);
   begin
      if Src /= null then
         Attach (Root, To_Dir, Src);
         Put_Line ("cp -r " & From & " -> " & To_Dir);
      end if;
   end Cp_R;

   function Du (E : Entry_Node) return Natural is
      Total : Natural := E.Size;
      Cur   : Tree := E.Child;
   begin
      while Cur /= null loop
         Total := Total + Du (Cur);
         Cur := Cur.Sibling;
      end loop;
      return Total;
   end Du;

   function Count (L : Tree; K : Kind) return Natural is
     (if L = null then 0
      else (if L.K = K then 1 else 0) + Count (L.Child, K) + Count (L.Sibling, K));

   procedure Find (L : Tree; Prefix, Suffix : String) is
      Cur : Tree := L;
   begin
      while Cur /= null loop
         declare
            Path : constant String := Prefix & "/" & Name_Of (Cur);
         begin
            if Cur.K = File and then Path'Length >= Suffix'Length
              and then Path (Path'Last - Suffix'Length + 1 .. Path'Last) = Suffix
            then
               Put_Line ("  found " & Path & Cur.Size'Image);
            end if;
            Find (Cur.Child, Path, Suffix);
         end;
         Cur := Cur.Sibling;
      end loop;
   end Find;

   procedure List (E : Entry_Node; Indent : Natural) is
      Cur : Tree := E.Child;
   begin
      Put_Line ((Indent * ' ') & Name_Of (E)
                & (if E.K = Dir then "/" else "")
                & " [" & Trim (Du (E)'Image, Ada.Strings.Left) & "]");
      while Cur /= null loop
         List (Cur, Indent + 2);
         Cur := Cur.Sibling;
      end loop;
   end List;

begin
   Mkdir_P (Root, "usr/local/bin");
   Mkdir_P (Root, "usr/share/doc");
   Mkdir_P (Root, "home/ann/src");
   Mkdir_P (Root, "home/bob");
   Touch (Root, "usr/local/bin/tool", 120);
   Touch (Root, "usr/share/doc/readme.txt", 7);
   Touch (Root, "home/ann/src/main.adb", 300);
   Touch (Root, "home/ann/src/util.adb", 150);
   Touch (Root, "home/ann/src/util.ads", 40);
   Touch (Root, "home/ann/notes.txt", 12);
   Touch (Root, "home/bob/todo.txt", 5);
   Touch (Root, "tmp/scratch/a.tmp", 1);
   Touch (Root, "tmp/scratch/b.tmp", 2);
   List (Root, 0);
   Put_Line ("dirs" & Count (Root, Dir)'Image & " files" & Count (Root, File)'Image);

   Put_Line ("find *.adb:");
   Find (Root.Child, "", ".adb");

   Cp_R ("home/ann/src", "home/bob");
   Mv ("tmp/scratch", "home/ann");
   Rm_R ("tmp");
   Rm_R ("nothing/here");
   Mv ("home/ann/src/util.ads", "usr/share/doc");
   List (Root, 0);
   Put_Line ("du home" & Du (Lookup (Root, "home"))'Image
             & " du /" & Du (Root)'Image);

   declare
      Snapshot : constant Tree := Root;
   begin
      Rm_R ("home/ann");
      Put_Line ("after rm du /" & Du (Root)'Image
                & " snapshot du" & Du (Snapshot)'Image);
      Root := Snapshot;
   end;
   Put_Line ("restored du /" & Du (Root)'Image);

   begin
      Attach (Root, "no/where", Make ("x", File, 1));
   exception
      when Constraint_Error =>
         Put_Line ("attach failed: no such directory");
   end;
   Put_Line ("final files" & Count (Root, File)'Image);
end Opt_Corpus3_E18_Filesys;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: // [637]
--  OUTPUT:   home/ [507]
--  OUTPUT:     ann/ [502]
--  OUTPUT:       notes.txt [12]
--  OUTPUT:       src/ [490]
--  OUTPUT:         main.adb [300]
--  OUTPUT:         util.adb [150]
--  OUTPUT:         util.ads [40]
--  OUTPUT:     bob/ [5]
--  OUTPUT:       todo.txt [5]
--  OUTPUT:   tmp/ [3]
--  OUTPUT:     scratch/ [3]
--  OUTPUT:       a.tmp [1]
--  OUTPUT:       b.tmp [2]
--  OUTPUT:   usr/ [127]
--  OUTPUT:     local/ [120]
--  OUTPUT:       bin/ [120]
--  OUTPUT:         tool [120]
--  OUTPUT:     share/ [7]
--  OUTPUT:       doc/ [7]
--  OUTPUT:         readme.txt [7]
--  OUTPUT: dirs 12 files 9
--  OUTPUT: find *.adb:
--  OUTPUT:   found /home/ann/src/main.adb 300
--  OUTPUT:   found /home/ann/src/util.adb 150
--  OUTPUT: cp -r home/ann/src -> home/bob
--  OUTPUT: mv tmp/scratch -> home/ann
--  OUTPUT: rm -r tmp
--  OUTPUT: rm -r nothing/here (missing)
--  OUTPUT: mv home/ann/src/util.ads -> usr/share/doc
--  OUTPUT: // [1127]
--  OUTPUT:   home/ [960]
--  OUTPUT:     ann/ [465]
--  OUTPUT:       notes.txt [12]
--  OUTPUT:       scratch/ [3]
--  OUTPUT:         a.tmp [1]
--  OUTPUT:         b.tmp [2]
--  OUTPUT:       src/ [450]
--  OUTPUT:         main.adb [300]
--  OUTPUT:         util.adb [150]
--  OUTPUT:     bob/ [495]
--  OUTPUT:       src/ [490]
--  OUTPUT:         main.adb [300]
--  OUTPUT:         util.adb [150]
--  OUTPUT:         util.ads [40]
--  OUTPUT:       todo.txt [5]
--  OUTPUT:   usr/ [167]
--  OUTPUT:     local/ [120]
--  OUTPUT:       bin/ [120]
--  OUTPUT:         tool [120]
--  OUTPUT:     share/ [47]
--  OUTPUT:       doc/ [47]
--  OUTPUT:         readme.txt [7]
--  OUTPUT:         util.ads [40]
--  OUTPUT: du home 960 du / 1127
--  OUTPUT: rm -r home/ann
--  OUTPUT: after rm du / 662 snapshot du 1127
--  OUTPUT: restored du / 1127
--  OUTPUT: attach failed: no such directory
--  OUTPUT: final files 12

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: // [637]
--  OUTPUT:   home/ [507]
--  OUTPUT:     ann/ [502]
--  OUTPUT:       notes.txt [12]
--  OUTPUT:       src/ [490]
--  OUTPUT:         main.adb [300]
--  OUTPUT:         util.adb [150]
--  OUTPUT:         util.ads [40]
--  OUTPUT:     bob/ [5]
--  OUTPUT:       todo.txt [5]
--  OUTPUT:   tmp/ [3]
--  OUTPUT:     scratch/ [3]
--  OUTPUT:       a.tmp [1]
--  OUTPUT:       b.tmp [2]
--  OUTPUT:   usr/ [127]
--  OUTPUT:     local/ [120]
--  OUTPUT:       bin/ [120]
--  OUTPUT:         tool [120]
--  OUTPUT:     share/ [7]
--  OUTPUT:       doc/ [7]
--  OUTPUT:         readme.txt [7]
--  OUTPUT: dirs 12 files 9
--  OUTPUT: find *.adb:
--  OUTPUT:   found /home/ann/src/main.adb 300
--  OUTPUT:   found /home/ann/src/util.adb 150
--  OUTPUT: cp -r home/ann/src -> home/bob
--  OUTPUT: mv tmp/scratch -> home/ann
--  OUTPUT: rm -r tmp
--  OUTPUT: rm -r nothing/here (missing)
--  OUTPUT: mv home/ann/src/util.ads -> usr/share/doc
--  OUTPUT: // [1127]
--  OUTPUT:   home/ [960]
--  OUTPUT:     ann/ [465]
--  OUTPUT:       notes.txt [12]
--  OUTPUT:       scratch/ [3]
--  OUTPUT:         a.tmp [1]
--  OUTPUT:         b.tmp [2]
--  OUTPUT:       src/ [450]
--  OUTPUT:         main.adb [300]
--  OUTPUT:         util.adb [150]
--  OUTPUT:     bob/ [495]
--  OUTPUT:       src/ [490]
--  OUTPUT:         main.adb [300]
--  OUTPUT:         util.adb [150]
--  OUTPUT:         util.ads [40]
--  OUTPUT:       todo.txt [5]
--  OUTPUT:   usr/ [167]
--  OUTPUT:     local/ [120]
--  OUTPUT:       bin/ [120]
--  OUTPUT:         tool [120]
--  OUTPUT:     share/ [47]
--  OUTPUT:       doc/ [47]
--  OUTPUT:         readme.txt [7]
--  OUTPUT:         util.ads [40]
--  OUTPUT: du home 960 du / 1127
--  OUTPUT: rm -r home/ann
--  OUTPUT: after rm du / 662 snapshot du 1127
--  OUTPUT: restored du / 1127
--  OUTPUT: attach failed: no such directory
--  OUTPUT: final files 12
