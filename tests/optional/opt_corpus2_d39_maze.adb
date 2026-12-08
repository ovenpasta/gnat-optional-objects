--  Corpus 2 (tools/review7/c/src/d39_maze.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Maze solver: the grid is an array of cells, each with an optional
--  "came from" record set during a breadth-first search; the BFS queue is
--  a pair of optional lists (front list for popping, back list for
--  pushing, reversed into the front when it runs empty); the path is
--  rebuilt as an optional list by following the came-from records and
--  drawn into the grid. Several mazes, including an unreachable target.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D39_Maze is

   W : constant := 21;
   H : constant := 11;
   subtype Col is Positive range 1 .. W;
   subtype Row is Positive range 1 .. H;

   type Pos is record
      R : Row;
      C : Col;
   end record;

   type Origin is record
      From  : Pos;
      Steps : Natural;
   end record;

   type Cell is record
      Wall : Boolean := False;
      Seen : null or Origin;
      Mark : Character := ' ';
   end record;

   type Grid is array (Row, Col) of Cell;

   type Pos_Cell is record
      P    : Pos;
      Next : null or Pos_Cell;
   end record;
   subtype Pos_List is null or Pos_Cell;

   type Queue is record
      Front, Back : Pos_List;
      Size        : Natural := 0;
   end record;

   procedure Push (Q : in out Queue; P : Pos) is
   begin
      Q.Back := Pos_Cell'(P, Q.Back);
      Q.Size := Q.Size + 1;
   end Push;

   procedure Pop (Q : in out Queue; P : out Pos) is
   begin
      if Q.Front = null then
         while Q.Back /= null loop
            Q.Front := Pos_Cell'(Q.Back.P, Q.Front);
            Q.Back := Q.Back.Next;
         end loop;
      end if;
      P := Q.Front.P;
      Q.Front := Q.Front.Next;
      Q.Size := Q.Size - 1;
   end Pop;

   function Make (Seed : Natural; Density : Positive) return Grid is
      G : Grid;
      S : Long_Long_Integer := Long_Long_Integer (Seed);
   begin
      for R in Row loop
         for C in Col loop
            S := (S * 1_103_515_245 + 12_345) mod 2**31;
            G (R, C).Wall := R = 1 or else R = H or else C = 1 or else C = W
              or else (S / 65536) mod 100 < Long_Long_Integer (Density);
         end loop;
      end loop;
      return G;
   end Make;

   procedure Solve (G : in out Grid; Start, Goal : Pos; Path : out Pos_List;
                    Expanded : out Natural) is
      Q   : Queue;
      Cur : Pos;
      type Delta_Array is array (1 .. 4) of Integer;
      DR  : constant Delta_Array := (-1, 1, 0, 0);
      DC  : constant Delta_Array := (0, 0, -1, 1);
   begin
      Path := null;
      Expanded := 0;
      G (Start.R, Start.C).Seen := Origin'(Start, 0);
      Push (Q, Start);
      while Q.Size > 0 loop
         Pop (Q, Cur);
         Expanded := Expanded + 1;
         exit when Cur = Goal;
         for D in DR'Range loop
            declare
               N : constant Pos := (Cur.R + DR (D), Cur.C + DC (D));
            begin
               if not G (N.R, N.C).Wall and then G (N.R, N.C).Seen = null then
                  G (N.R, N.C).Seen :=
                    Origin'(Cur, G (Cur.R, Cur.C).Seen.Steps + 1);
                  Push (Q, N);
               end if;
            end;
         end loop;
      end loop;
      if G (Goal.R, Goal.C).Seen /= null then
         Cur := Goal;
         loop
            Path := Pos_Cell'(Cur, Path);
            exit when Cur = Start;
            Cur := G (Cur.R, Cur.C).Seen.From;
         end loop;
      end if;
   end Solve;

   function Length (L : Pos_List) return Natural is
     (if L = null then 0 else 1 + Length (L.Next));

   procedure Draw (G : in out Grid; Path : Pos_List) is
      Cur : Pos_List := Path;
   begin
      while Cur /= null loop
         G (Cur.P.R, Cur.P.C).Mark := '*';
         Cur := Cur.Next;
      end loop;
      for R in Row loop
         for C in Col loop
            Put (if G (R, C).Wall then '#'
                 elsif G (R, C).Mark /= ' ' then G (R, C).Mark
                 elsif G (R, C).Seen /= null then '.'
                 else ' ');
         end loop;
         New_Line;
      end loop;
   end Draw;

   procedure Run (Seed : Natural; Density : Positive) is
      G        : Grid := Make (Seed, Density);
      Start    : constant Pos := (2, 2);
      Goal     : constant Pos := (H - 1, W - 1);
      Path     : Pos_List;
      Expanded : Natural;
      Valid    : Boolean := True;
   begin
      G (Start.R, Start.C).Wall := False;
      G (Goal.R, Goal.C).Wall := False;
      Solve (G, Start, Goal, Path, Expanded);
      if Path /= null then
         declare
            Cur : Pos_List := Path;
         begin
            while Cur.Next /= null loop
               Valid := Valid and then
                 abs (Cur.P.R - Cur.Next.P.R) + abs (Cur.P.C - Cur.Next.P.C) = 1;
               Cur := Cur.Next;
            end loop;
         end;
         Put_Line ("seed" & Seed'Image & ": path length" & Length (Path)'Image
                   & " steps" & G (Goal.R, Goal.C).Seen.Steps'Image
                   & " expanded" & Expanded'Image & " valid " & Valid'Image);
      else
         Put_Line ("seed" & Seed'Image & ": unreachable, expanded" & Expanded'Image);
      end if;
      Draw (G, Path);
   end Run;
begin
   Run (1, 20);
   Run (42, 28);
   Run (7, 45);
   Run (99, 1);
end Opt_Corpus2_D39_Maze;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: seed 1: path length 27 steps 26 expanded 115 valid TRUE
--  OUTPUT: #####################
--  OUTPUT: #*#.......# #...    #
--  OUTPUT: #*.#.#.....# #...   #
--  OUTPUT: #****.##..## #....  #
--  OUTPUT: #..#*..#....#...#..##
--  OUTPUT: #..#*.....#.#.......#
--  OUTPUT: #..#*.##.....#....#.#
--  OUTPUT: #..#*****.##...#..#.#
--  OUTPUT: #......#************#
--  OUTPUT: #....##....#....###*#
--  OUTPUT: #####################
--  OUTPUT: seed 42: unreachable, expanded 2
--  OUTPUT: #####################
--  OUTPUT: #.##            ##  #
--  OUTPUT: #.# #      ##   ##  #
--  OUTPUT: ##     # #   #   # ##
--  OUTPUT: #   #          #### #
--  OUTPUT: #        ##  #    # #
--  OUTPUT: #    #   #      #  ##
--  OUTPUT: #          # #      #
--  OUTPUT: ## ## ## # # #     ##
--  OUTPUT: # #  #    #  ###    #
--  OUTPUT: #####################
--  OUTPUT: seed 7: unreachable, expanded 7
--  OUTPUT: #####################
--  OUTPUT: #...##  # ##    ### #
--  OUTPUT: #..###   #   # ###  #
--  OUTPUT: ##.# ###   #        #
--  OUTPUT: ##.# ### ## #  #  ###
--  OUTPUT: # ##  # ##   #     ##
--  OUTPUT: #  #  ##  ###   # # #
--  OUTPUT: ## #    ##  #  # ## #
--  OUTPUT: #  ### # #  ##   ####
--  OUTPUT: #  ##     #  ## # # #
--  OUTPUT: #####################
--  OUTPUT: seed 99: path length 27 steps 26 expanded 171 valid TRUE
--  OUTPUT: #####################
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*******************#
--  OUTPUT: #####################

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: seed 1: path length 27 steps 26 expanded 115 valid TRUE
--  OUTPUT: #####################
--  OUTPUT: #*#.......# #...    #
--  OUTPUT: #*.#.#.....# #...   #
--  OUTPUT: #****.##..## #....  #
--  OUTPUT: #..#*..#....#...#..##
--  OUTPUT: #..#*.....#.#.......#
--  OUTPUT: #..#*.##.....#....#.#
--  OUTPUT: #..#*****.##...#..#.#
--  OUTPUT: #......#************#
--  OUTPUT: #....##....#....###*#
--  OUTPUT: #####################
--  OUTPUT: seed 42: unreachable, expanded 2
--  OUTPUT: #####################
--  OUTPUT: #.##            ##  #
--  OUTPUT: #.# #      ##   ##  #
--  OUTPUT: ##     # #   #   # ##
--  OUTPUT: #   #          #### #
--  OUTPUT: #        ##  #    # #
--  OUTPUT: #    #   #      #  ##
--  OUTPUT: #          # #      #
--  OUTPUT: ## ## ## # # #     ##
--  OUTPUT: # #  #    #  ###    #
--  OUTPUT: #####################
--  OUTPUT: seed 7: unreachable, expanded 7
--  OUTPUT: #####################
--  OUTPUT: #...##  # ##    ### #
--  OUTPUT: #..###   #   # ###  #
--  OUTPUT: ##.# ###   #        #
--  OUTPUT: ##.# ### ## #  #  ###
--  OUTPUT: # ##  # ##   #     ##
--  OUTPUT: #  #  ##  ###   # # #
--  OUTPUT: ## #    ##  #  # ## #
--  OUTPUT: #  ### # #  ##   ####
--  OUTPUT: #  ##     #  ## # # #
--  OUTPUT: #####################
--  OUTPUT: seed 99: path length 27 steps 26 expanded 171 valid TRUE
--  OUTPUT: #####################
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*******************#
--  OUTPUT: #####################

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: seed 1: path length 27 steps 26 expanded 115 valid TRUE
--  OUTPUT: #####################
--  OUTPUT: #*#.......# #...    #
--  OUTPUT: #*.#.#.....# #...   #
--  OUTPUT: #****.##..## #....  #
--  OUTPUT: #..#*..#....#...#..##
--  OUTPUT: #..#*.....#.#.......#
--  OUTPUT: #..#*.##.....#....#.#
--  OUTPUT: #..#*****.##...#..#.#
--  OUTPUT: #......#************#
--  OUTPUT: #....##....#....###*#
--  OUTPUT: #####################
--  OUTPUT: seed 42: unreachable, expanded 2
--  OUTPUT: #####################
--  OUTPUT: #.##            ##  #
--  OUTPUT: #.# #      ##   ##  #
--  OUTPUT: ##     # #   #   # ##
--  OUTPUT: #   #          #### #
--  OUTPUT: #        ##  #    # #
--  OUTPUT: #    #   #      #  ##
--  OUTPUT: #          # #      #
--  OUTPUT: ## ## ## # # #     ##
--  OUTPUT: # #  #    #  ###    #
--  OUTPUT: #####################
--  OUTPUT: seed 7: unreachable, expanded 7
--  OUTPUT: #####################
--  OUTPUT: #...##  # ##    ### #
--  OUTPUT: #..###   #   # ###  #
--  OUTPUT: ##.# ###   #        #
--  OUTPUT: ##.# ### ## #  #  ###
--  OUTPUT: # ##  # ##   #     ##
--  OUTPUT: #  #  ##  ###   # # #
--  OUTPUT: ## #    ##  #  # ## #
--  OUTPUT: #  ### # #  ##   ####
--  OUTPUT: #  ##     #  ## # # #
--  OUTPUT: #####################
--  OUTPUT: seed 99: path length 27 steps 26 expanded 171 valid TRUE
--  OUTPUT: #####################
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*******************#
--  OUTPUT: #####################

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: seed 1: path length 27 steps 26 expanded 115 valid TRUE
--  OUTPUT: #####################
--  OUTPUT: #*#.......# #...    #
--  OUTPUT: #*.#.#.....# #...   #
--  OUTPUT: #****.##..## #....  #
--  OUTPUT: #..#*..#....#...#..##
--  OUTPUT: #..#*.....#.#.......#
--  OUTPUT: #..#*.##.....#....#.#
--  OUTPUT: #..#*****.##...#..#.#
--  OUTPUT: #......#************#
--  OUTPUT: #....##....#....###*#
--  OUTPUT: #####################
--  OUTPUT: seed 42: unreachable, expanded 2
--  OUTPUT: #####################
--  OUTPUT: #.##            ##  #
--  OUTPUT: #.# #      ##   ##  #
--  OUTPUT: ##     # #   #   # ##
--  OUTPUT: #   #          #### #
--  OUTPUT: #        ##  #    # #
--  OUTPUT: #    #   #      #  ##
--  OUTPUT: #          # #      #
--  OUTPUT: ## ## ## # # #     ##
--  OUTPUT: # #  #    #  ###    #
--  OUTPUT: #####################
--  OUTPUT: seed 7: unreachable, expanded 7
--  OUTPUT: #####################
--  OUTPUT: #...##  # ##    ### #
--  OUTPUT: #..###   #   # ###  #
--  OUTPUT: ##.# ###   #        #
--  OUTPUT: ##.# ### ## #  #  ###
--  OUTPUT: # ##  # ##   #     ##
--  OUTPUT: #  #  ##  ###   # # #
--  OUTPUT: ## #    ##  #  # ## #
--  OUTPUT: #  ### # #  ##   ####
--  OUTPUT: #  ##     #  ## # # #
--  OUTPUT: #####################
--  OUTPUT: seed 99: path length 27 steps 26 expanded 171 valid TRUE
--  OUTPUT: #####################
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*..................#
--  OUTPUT: #*******************#
--  OUTPUT: #####################
