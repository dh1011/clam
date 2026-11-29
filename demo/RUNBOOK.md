# Demo: shell, help, then a delegated job

This demo shows the problem clam solves. You keep working in a normal Bash prompt. You ask how to use an advanced command in plain English. Then you hand off a multi-step file job without leaving the terminal, and the agent needs a `y` before it changes anything.

It takes about two minutes. It uses the built-in agent (OpenAI `gpt-6-luna`) and touches only a throwaway fixture folder.

## Files

| File | What it does |
|---|---|
| `make-fixture.sh DIR` | Builds the fixture folder: nested folders (some with spaces in their names), 6 files that match the rename pattern, one of which collides with an existing file, and 6 look-alike files that must not change. It refuses a `DIR` that already exists, unless that folder is a fixture it made earlier. |
| `verify.sh DIR` | Checks the result: 4 files renamed with their content intact, the colliding file not overwritten, the 6 unrelated files unchanged, and 12 files in total. Prints `PASS` or `FAIL`. |
| `record.sh OUTDIR` | Builds a fresh fixture in `OUTDIR/clam-demo` and starts a recorded Bash session there (`script` with a timing file), with clam loaded, a clean prompt and a fresh conversation. |
| `render-video.py` | Turns a recording into an MP4 (`pip install pyte pillow imageio-ffmpeg`). Long waits on the model are shortened. |
| `recording/` | The take recorded on 2026-11-29: `typescript` + `timing` (a replayable terminal recording) and `transcript.txt` (plain text). `docs/demo-rename.mp4` and `docs/demo-rename.gif` are rendered from it. |

## Run it

```sh
make
```

```sh
export OPENAI_API_KEY=...
```

```sh
demo/record.sh /tmp/clam-take
```

Type the lines below one at a time. At each `Allow this action? [y/N]`, read the command before you answer. Type `exit` when you are done.

### 1. The shell still behaves like a shell

```sh
pwd
```

```sh
ls
```

```sh
git --version
```

These run instantly as normal commands. clam only steps in when a line's first word is not a command and the line reads like an English sentence.

### 2. Ask for help with a command, without running it

```text
How do I use find to list files modified in the last seven days, and how does it handle filenames with spaces? Just explain, do not run anything.
```

The agent explains `find . -type f -mtime -7` and `-print0` / `xargs -0`, and runs nothing. No `clam: run_command` line appears.

### 3. Hand off the rename

```text
Rename every text file called Meeting Notes followed by a date in this folder and all its subfolders, so that the new name is lowercase with hyphens instead of spaces. Leave every other file alone, never overwrite an existing file, and show me the plan before you change anything.
```

What happened in the recorded take:

1. The agent asked to run a few read-only commands: a `find` for the matching files, then a loop that only prints whether each target name is free. Its first loop would also have put hyphens in the folder names. It noticed that from the output and fixed the loop before planning. Answer `y` to each after reading it.
2. It showed a plan as a list. It marked the `projects/website` file as **skipped because the target already exists**. It also included `Meeting Notes 2026-02-12.md`, treating `.md` as a text file too (both takes did this).
3. Correct it in plain English:

   ```text
   Not the markdown file, only the ones ending in txt. Go ahead with those four.
   ```

4. It asked to run a script that renames exactly the four `.txt` files and leaves folder names alone. Before each move it checks that the target does not exist, and it uses `mv -n`. Read the script, then answer `y`.

That correction step is the point of the demo. The agent's first plan was reasonable but not what was meant. Because you saw the plan before anything changed, a plain-English follow-up fixed it.

### 4. Check the result

```sh
find . -type f -name "*eeting*" | sort
```

```sh
"$CLAM_DEMO/verify.sh" .
```

`record.sh` sets `CLAM_DEMO` to this folder. The expected output ends with `PASS`.

## Watch the recording

```sh
scriptreplay -T demo/recording/timing demo/recording/typescript
```

Add `-d 2` to play it at double speed. `demo/recording/transcript.txt` is the same session as plain text. It ends with `verify.sh` printing `PASS`.

To make an MP4 from it (this is how `docs/demo-rename.mp4` was made):

```sh
python3 demo/render-video.py --max-pause 3 --tail 6 demo/recording/timing demo/recording/typescript clam-demo.mp4
```

The README's GIF is made from that MP4 with the ffmpeg that `imageio-ffmpeg` installs:

```sh
ffmpeg -i clam-demo.mp4 -vf "fps=8,split[a][b];[a]palettegen=max_colors=32:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" docs/demo-rename.gif
```

VHS (used for `docs/demo.tape`) also needs `ttyd`, which was not installed where this take was made, so this take is a `script` recording instead.

## Things to know when you adapt it

- **Each take is different.** The agent is a live model. In an earlier trial run it also included the `.md` file the first time, and even after being told to drop it, its next proposed command still renamed it. Answering `n` at the approval prompt stopped that; nothing changed, and its next proposal was correct. Read every approval before answering `y`.
- **Requests must be plain words.** clam treats a line as English only if every word is letters or a number. A filename such as `Meeting Notes 2026-01-05.txt`, a hyphenated word such as `meeting-notes`, or a `YYYY-MM-DD` placeholder makes the line look like a command, so Bash prints `command not found` instead of asking the agent. Describe names in words, such as "Meeting Notes followed by a date" or "ending in txt". You can test a line with `clam check -- "LINE"; echo $?` (0 means English).
- **Avoid shell characters in Bash.** Bash parses the line before clam sees it. An apostrophe (`don't`) opens a quote, backticks run a command, and `?` or `*` can match files. A sentence that ends in `?` worked here because no file name matched.
- **The first word must not be a command.** "find files named…" would run `find`. "Find" with a capital F is not a command on Linux, but it is easier to start with a word that is not a command at all, such as "Rename", "How" or "Please".
- **Read-only commands still ask.** Only `pwd`, `ls`, `ls -la`, `git status --short` and `git diff --no-ext-diff` run without a prompt. Anything else, including `find`, asks first. `clam auto on` would skip every prompt, so do not use it for this demo.
