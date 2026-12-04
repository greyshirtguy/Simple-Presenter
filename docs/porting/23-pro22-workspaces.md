[Porting](README.md)

# ProPresenter 22's workspaces

ProPresenter 22 keeps a workspace in a new form, and turns the old form into it by
itself. The maintainer means to explore having the Mac and Windows apps open such a
workspace, and this page is what is known and what is planned, so that the two apps are
built from the start in a way that can take it. **Nothing of it has been built or tried
in any of the apps, and its format has not been looked at by anyone working on this
project.** Treat everything below about the format as the maintainer's account, and
everything about the design as a plan.

## What the maintainer has said (2026-12-04)

- The new workspace is **a SQLite database whose rows hold Loro documents as blobs**,
  with some files around it. (Loro is a library of CRDTs: documents that several copies
  can change apart and merge again, which is what a synced workspace needs.)
- ProPresenter 22 converts workspaces to it, and can **export a workspace in the old
  form** ("export as legacy workspace"), which Simple Presenter reads today.
- The plan, in the maintainer's order:
  1. **Read such a workspace in place, read only**, on the Mac and on Windows. In place,
     because there is no simple or elegant way to copy one (which is why this is the one
     exception to the rule that the apps work on their own copies).
  2. Later, and carefully, explore **making changes** to one.
  3. "The icing on the cake", one day: have the app take part as **a client of
     ProPresenter's cloud sync**, for workspaces synced there, as a valid licensed seat,
     honouring the number of seats paid for. The maintainer calls this very risky to
     data and puts it on the "check that out one day" list.
- The Linux app joins only late, and only if a way is found to take part as a licensed
  seat in the cloud sync: ProPresenter does not run on Linux, so there is no workspace
  of this kind on a Linux machine to read.

## What it asks of the design now

The apps are not to build any of this yet. They are to be built so that adding it does
not mean taking them apart. Four things:

1. **A workspace is a source, not a folder.** `ProFiles` (the piece every port has:
   [02-the-shape-of-a-port.md](02-the-shape-of-a-port.md)) reads a workspace through one
   interface with two kinds behind it: the folder of files (read and write, as on Linux)
   and, later, the ProPresenter 22 store (read only). Everything above it works on the
   plain data either gives: libraries, presentations, playlists, media, themes, the
   configuration. Nothing above `ProFiles` opens a file by a path made from the
   workspace's folder. The Linux app's code assumes a folder throughout; the ports
   should not.
2. **Things are known by their ids, not their paths.** A presentation, a playlist, a
   piece of media is identified by the UUID ProPresenter gives it, and its place on disk
   (if it has one) is a detail of the folder source. The Linux app already finds most
   things by id first and path second (Part 01); keep that, and make it the only way.
3. **A workspace can be read only, and the app says so.** Every action that would write
   has to be able to refuse, plainly ("this workspace is ProPresenter 22's and is
   opened read only"), and nothing may write on the way in: the Linux app makes three
   folders and a media playlists file when it opens a workspace that lacks them
   ([Part 01](parts/01-workspace-library-playlists.md)), which must not happen to a
   read-only source. What the app would have written to ProPresenter's files while a
   show runs (the live look, a timer's state) is kept in memory, or in the app's own
   settings, for a read-only workspace.
4. **Changes from outside are expected.** ProPresenter 22 may be running and writing to
   the workspace while the app reads it. The folder source already watches for changes
   and rebuilds only what differs; the store source will do the same from a fresh
   snapshot (below).

## When it is explored: rules for not risking the data

The workspace is the person's, it is live, and it may be syncing to the cloud. A wrong
write could spread to every copy of it. So, until the maintainer decides otherwise:

- **Never open the database for writing.** Not by accident, not to try something.
- **Read from a snapshot, not the live file.** Open the live database read only
  (`file:<path>?mode=ro` as a URI) and copy it with SQLite's own backup API
  (`sqlite3_backup_init` and the rest) into a temporary file of the app's own; then read
  the copy. The backup API gives a consistent copy even while ProPresenter writes, which
  a plain file copy of a database and its `-wal` file does not. Be aware that a reader
  of a database in WAL mode may still create or touch the `-shm` file beside it (to
  check, and to choose knowingly). Never open the live file with `immutable=1` while
  ProPresenter may be running: SQLite would then trust it not to change and could read
  a torn state.
- **Explore on copies.** For anything beyond reading (and for reading, while learning
  the format), work on a copy of the whole workspace made while ProPresenter is closed,
  never on the one ProPresenter uses, and never on one that syncs.
- **Keep the person's content out of the repository.** The format's structure may be
  written down (table names, columns, the shape of a Loro document, which field means
  what); the songs, media, names and texts in a workspace may not, as for the old
  format (`AGENTS.md`). Test databases made in ProPresenter 22 from public-domain or
  made-up words are fine to commit, and are what tests should use.
- **Changing it** is a decision for the maintainer when the reading is solid. A change
  that ProPresenter does not expect could be repeated to every device the workspace
  syncs to. If it is ever tried: on a copy that does not sync; through Loro's own
  operations rather than by rewriting a blob, so that the change merges as
  ProPresenter's own would; and checked by opening the copy in ProPresenter 22.
- **The cloud** is not to be touched without the maintainer's word for each step. Use
  only the maintainer's own account, never share or log a credential, never get round a
  licence check or a seat limit, and read ProPresenter's terms on third-party clients
  first. If the terms or the seat count do not allow it, it is not done.

## Exploring the format

What a session will want when the maintainer says to start:

- **Look at the database's shape:** `sqlite3 <copy> .schema` and `.tables`, row counts,
  which tables hold blobs.
- **Read a Loro blob:** Loro's own libraries import a document from its bytes and give
  its whole value as JSON (for instance, in JavaScript, `loro-crdt`'s `LoroDoc`,
  `doc.import(bytes)`, then `doc.toJSON()`; there are bindings for Python too: to
  check). Do this on a copy, in a scratch folder, and do not commit what comes out.
- **Map it to what the app knows.** The old format is protobuf
  (`third_party/ProPresenter7-Proto/autogen-proto`); find how much of the new one is
  the same data in another wrapping (it may well be: the same ids, the same fields by
  other names), and write the map, structure only, into a page beside this one. A
  presentation read from the store should become the same plain data a `.pro` file
  gives, so that everything above `ProFiles` works unchanged.
- **Compare with an exported legacy workspace.** ProPresenter 22 exports the same
  workspace in the old form, which the app reads already. One workspace in both forms
  is the best test there is: everything read from the store should equal what is read
  from the export.
- **Which version of Loro ProPresenter 22 writes** matters: Loro's encoding has
  versions, and a reader must understand the one in the file (to check).

## Libraries

Agreed in principle by the maintainer ("dependencies that make sense"):

- **SQLite**: on the Mac it is part of the system (`libsqlite3`, from C or through a
  thin Swift wrapper of the app's own); on Windows, `Microsoft.Data.Sqlite` or SQLite's
  own library through P/Invoke. Public domain.
- **Loro**: written in Rust, MIT-licensed. For Swift there is `loro-swift`, a Swift
  package over the Rust library (to check its state and the Loro version it carries).
  For C# there is no binding known here: the likely ways are generating one from
  Loro's FFI crate (`loro-ffi`, made for generated bindings) with a C# generator, or a
  small Rust library of the app's own with a C interface ("import these bytes, give me
  JSON") called by P/Invoke. To check, and to choose with the maintainer, since it
  brings a Rust build into the Windows app.
