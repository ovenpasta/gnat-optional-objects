--  Corpus 2 (tools/review7/c/src/d18_scene.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Scene graph of shapes as a variant record: groups hold an optional list
--  of children (each child is a Shape with an optional Next sibling),
--  transforms wrap an optional inner shape. Bounding boxes, area, flatten,
--  translation in place, removal of tiny shapes, ungrouping (replacing a
--  group by its first child), cloning and comparison.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D18_Scene is

   type Kind is (Circle, Rect, Group, Move);

   type Shape (K : Kind := Circle) is record
      Next : null or Shape;               --  next sibling in a group
      case K is
         when Circle =>
            Cx, Cy, R : Integer;
         when Rect =>
            X0, Y0, X1, Y1 : Integer;
         when Group =>
            Name     : String (1 .. 4);
            Children : null or Shape;
         when Move =>
            Dx, Dy : Integer;
            Inner  : null or Shape;
      end case;
   end record;

   subtype Opt is null or Shape;

   type Box is record
      Lx, Ly, Hx, Hy : Integer;
   end record;
   Empty_Box : constant Box := (Integer'Last, Integer'Last,
                                Integer'First, Integer'First);

   function Union (A, B : Box) return Box is
     ((Integer'Min (A.Lx, B.Lx), Integer'Min (A.Ly, B.Ly),
       Integer'Max (A.Hx, B.Hx), Integer'Max (A.Hy, B.Hy)));

   function Shift (B : Box; Dx, Dy : Integer) return Box is
     (if B = Empty_Box then B else (B.Lx + Dx, B.Ly + Dy, B.Hx + Dx, B.Hy + Dy));

   function Bounds_List (S : Opt) return Box;

   function Bounds (S : Opt) return Box is
   begin
      if S = null then
         return Empty_Box;
      end if;
      case S.K is
         when Circle =>
            return (S.Cx - S.R, S.Cy - S.R, S.Cx + S.R, S.Cy + S.R);
         when Rect =>
            return (S.X0, S.Y0, S.X1, S.Y1);
         when Group =>
            return Bounds_List (S.Children);
         when Move =>
            return Shift (Bounds_List (S.Inner), S.Dx, S.Dy);
      end case;
   end Bounds;

   function Bounds_List (S : Opt) return Box is
     (if S = null then Empty_Box else Union (Bounds (S), Bounds_List (S.Next)));

   function Area_List (S : Opt) return Natural;

   function Area (S : Opt) return Natural is
     (if S = null then 0
      else (case S.K is
               when Circle => 3 * S.R * S.R,
               when Rect   => (S.X1 - S.X0) * (S.Y1 - S.Y0),
               when Group  => Area_List (S.Children),
               when Move   => Area_List (S.Inner)))
   with Pre => True;

   function Area_List (S : Opt) return Natural is
     (if S = null then 0 else Area (S) + Area_List (S.Next));

   function Count (S : Opt) return Natural is
     (if S = null then 0
      else 1 + (case S.K is
                   when Group => Count (S.Children),
                   when Move  => Count (S.Inner),
                   when others => 0) + Count (S.Next));

   procedure Translate (S : in out Opt; Dx, Dy : Integer) is
   begin
      if S = null then
         return;
      end if;
      case S.K is
         when Circle =>
            S.Cx := S.Cx + Dx;
            S.Cy := S.Cy + Dy;
         when Rect =>
            S.X0 := S.X0 + Dx; S.X1 := S.X1 + Dx;
            S.Y0 := S.Y0 + Dy; S.Y1 := S.Y1 + Dy;
         when Group =>
            Translate (S.Children, Dx, Dy);
         when Move =>
            S.Dx := S.Dx + Dx;
            S.Dy := S.Dy + Dy;
      end case;
      Translate (S.Next, Dx, Dy);
   end Translate;

   --  remove shapes with area < Min from sibling lists (recursively)
   procedure Prune (S : in out Opt; Min : Natural) is
   begin
      if S = null then
         return;
      end if;
      Prune (S.Next, Min);
      case S.K is
         when Group => Prune (S.Children, Min);
         when Move  => Prune (S.Inner, Min);
         when others => null;
      end case;
      if S.K in Circle | Rect and then Area (S) < Min then
         S := S.Next;
      end if;
   end Prune;

   --  push all Move transforms down into the leaves
   function Flatten (S : Opt; Dx, Dy : Integer) return Opt is
   begin
      if S = null then
         return null;
      end if;
      case S.K is
         when Circle =>
            return Shape'(Circle, Flatten (S.Next, Dx, Dy),
                          S.Cx + Dx, S.Cy + Dy, S.R);
         when Rect =>
            return Shape'(Rect, Flatten (S.Next, Dx, Dy),
                          S.X0 + Dx, S.Y0 + Dy, S.X1 + Dx, S.Y1 + Dy);
         when Group =>
            return Shape'(Group, Flatten (S.Next, Dx, Dy), S.Name,
                          Flatten (S.Children, Dx, Dy));
         when Move =>
            declare
               Inner : Opt := Flatten (S.Inner, Dx + S.Dx, Dy + S.Dy);
               Last  : constant Opt := Flatten (S.Next, Dx, Dy);
            begin
               if Inner = null then
                  return Last;
               elsif Inner.Next = null then
                  Inner.Next := Last;
                  return Inner;
               else
                  return Shape'(Group, Last, "flat", Inner);
               end if;
            end;
      end case;
   end Flatten;

   procedure Append_Last (S : in out Opt; Rest : Opt);

   procedure Ungroup (S : in out Opt) is
   begin
      if S /= null and then S.K = Group and then S.Children /= null then
         declare
            Rest : constant Opt := S.Next;
         begin
            S := S.Children;
            if S.Next = null then
               S.Next := Rest;
            else
               Append_Last (S.Next, Rest);
            end if;
         end;
      end if;
   end Ungroup;

   procedure Append_Last (S : in out Opt; Rest : Opt) is
   begin
      if S = null then
         S := Rest;
      else
         Append_Last (S.Next, Rest);
      end if;
   end Append_Last;

   procedure Show (Title : String; S : Opt) is
      B : constant Box := Bounds_List (S);
   begin
      Put_Line (Title & ": count" & Count (S)'Image & " area"
                & Area_List (S)'Image & " box" & B.Lx'Image & B.Ly'Image
                & B.Hx'Image & B.Hy'Image);
   end Show;

   Scene, Copy, Flat : Opt;
begin
   Scene := Shape'(Group, null, "root",
     Shape'(Circle, Shape'(Rect, Shape'(Move,
              Shape'(Group, null, "kids",
                     Shape'(Circle, Shape'(Circle, null, 0, 0, 1), 5, 5, 2)),
              10, 20,
              Shape'(Rect, Shape'(Circle, null, 1, 1, 1), 0, 0, 4, 3)),
            -5, -5, 5, 5),
            0, 0, 3));
   Show ("scene", Scene);
   Copy := Scene;
   Translate (Copy, 100, 0);
   Show ("copy moved", Copy);
   Show ("scene still", Scene);
   Put_Line ("equal: " & Boolean'Image (Copy = Scene));

   Flat := Flatten (Scene, 0, 0);
   Show ("flat", Flat);

   Prune (Scene, 10);
   Show ("pruned", Scene);
   Ungroup (Scene);
   Show ("ungrouped", Scene);
   Ungroup (Copy.Children.Next.Next.Next);
   Show ("copy partly ungrouped", Copy);

   Copy.Children.Next := Flat;
   Show ("grafted", Copy);
   Flat := null;
   Scene := Copy.Children;
   Copy := null;
   Show ("final", Scene);
end Opt_Corpus2_D18_Scene;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: scene: count 9 area 157 box-5-5 14 23
--  OUTPUT: copy moved: count 9 area 157 box 95-5 114 23
--  OUTPUT: scene still: count 9 area 157 box-5-5 14 23
--  OUTPUT: equal: FALSE
--  OUTPUT: flat: count 9 area 157 box-5-5 14 23
--  OUTPUT: pruned: count 7 area 151 box-5-5 14 23
--  OUTPUT: ungrouped: count 6 area 151 box-5-5 14 23
--  OUTPUT: copy partly ungrouped: count 8 area 157 box 95-5 114 23
--  OUTPUT: grafted: count 11 area 184 box-5-5 103 23
--  OUTPUT: final: count 10 area 184 box-5-5 103 23

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: scene: count 9 area 157 box-5-5 14 23
--  OUTPUT: copy moved: count 9 area 157 box 95-5 114 23
--  OUTPUT: scene still: count 9 area 157 box-5-5 14 23
--  OUTPUT: equal: FALSE
--  OUTPUT: flat: count 9 area 157 box-5-5 14 23
--  OUTPUT: pruned: count 7 area 151 box-5-5 14 23
--  OUTPUT: ungrouped: count 6 area 151 box-5-5 14 23
--  OUTPUT: copy partly ungrouped: count 8 area 157 box 95-5 114 23
--  OUTPUT: grafted: count 11 area 184 box-5-5 103 23
--  OUTPUT: final: count 10 area 184 box-5-5 103 23

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: scene: count 9 area 157 box-5-5 14 23
--  OUTPUT: copy moved: count 9 area 157 box 95-5 114 23
--  OUTPUT: scene still: count 9 area 157 box-5-5 14 23
--  OUTPUT: equal: FALSE
--  OUTPUT: flat: count 9 area 157 box-5-5 14 23
--  OUTPUT: pruned: count 7 area 151 box-5-5 14 23
--  OUTPUT: ungrouped: count 6 area 151 box-5-5 14 23
--  OUTPUT: copy partly ungrouped: count 8 area 157 box 95-5 114 23
--  OUTPUT: grafted: count 11 area 184 box-5-5 103 23
--  OUTPUT: final: count 10 area 184 box-5-5 103 23

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: scene: count 9 area 157 box-5-5 14 23
--  OUTPUT: copy moved: count 9 area 157 box 95-5 114 23
--  OUTPUT: scene still: count 9 area 157 box-5-5 14 23
--  OUTPUT: equal: FALSE
--  OUTPUT: flat: count 9 area 157 box-5-5 14 23
--  OUTPUT: pruned: count 7 area 151 box-5-5 14 23
--  OUTPUT: ungrouped: count 6 area 151 box-5-5 14 23
--  OUTPUT: copy partly ungrouped: count 8 area 157 box 95-5 114 23
--  OUTPUT: grafted: count 11 area 184 box-5-5 103 23
--  OUTPUT: final: count 10 area 184 box-5-5 103 23
