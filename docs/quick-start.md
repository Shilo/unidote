# Quick Start

Clone → rebrand → add logic → mirror. Under two minutes to a working scaffold.

## Prerequisites

- [.NET SDK 8+](https://dotnet.microsoft.com/download)
- Either **Unity 6.4+** or **Godot 4.6+** (.NET build) — only required to run the sample projects

## 1. Use the template

Click **Use this template → Create a new repository** on the [GitHub page](https://github.com/shilo/unidote), then clone your fork:

```sh
git clone https://github.com/<owner>/<your-fork>.git
cd <your-fork>
```

## 2. Rebrand

Run the rename script from the repo root. It reads the current project name from the `.slnx` (or `.sln`) file (falling back to `Unidote` if no solution file exists) and the current author from `samples/UnidoteUnityDemo/Packages/dev.shilogic.unidote/package.json` (falling back to `Shilo` if that file is missing), prompts for replacements, then rewrites every matching PascalCase / kebab-case / display occurrence across `src/`, `samples/`, `scripts/`, `.github/`, `docs/`, the solution file, and root config files such as `.gitignore` and `.gitattributes`.

=== "macOS · Linux · Git Bash"

    ```sh
    bash scripts/init.sh
    ```

=== "Windows PowerShell"

    ```powershell
    .\scripts\init.ps1 -NoPause
    ```

Two prompts, each producing two case variants:

- **Project Name** — e.g. `My Project`. Produces `MyProject` (PascalCase, spaces removed) for namespaces, assembly names, and folders; `my-project` (kebab-case) for URL slugs, UPM package IDs, and concurrency groups. Single-token input like `MyProject` becomes `myproject`.
- **Author Name** — e.g. `John Doe`. Produces `JohnDoe` (PascalCase, spaces removed) for uppercase/code-style references; `john-doe` (kebab-case) for lowercase identifiers like UPM IDs (`com.john-doe.my-project`), GitHub slugs, and doc URLs (`john-doe.github.io`). Single-token input like `JohnDoe` becomes `johndoe`.

!!! tip "Input forms accepted"
Both prompts accept a Title Case phrase (`My Project`, `John Doe`) **or** a single-token Pascal/camelCase value (`MyProject`, `JohnDoe`). Spaces are removed for PascalCase and converted to `-` for kebab-case. If there are no spaces, the Pascal form is preserved and the kebab form is just lowercased.

!!! note "Unidote / Shilo are reserved placeholders"
Do **not** rename `Unidote` or `Shilo` by hand — those strings are the anchors the rename script keys off. Run `init.sh` / `init.ps1` instead.

## 3. Add Core logic

Open `src/Unidote.Core/Unidote.cs` (or rename-equivalent) and start adding types. The class is intentionally empty — this is where your engine-agnostic business logic lives.

```csharp title="src/Unidote.Core/Unidote.cs"
namespace Unidote;

public static class Unidote
{
    // Your code here.
}
```

Rules for Core:

- Target `netstandard2.1`. Works on Unity IL2CPP and Godot net8.0.
- Zero references to `UnityEngine`, `UnityEditor`, `Godot`, or `GodotSharp`.
- Use `System.Numerics.Vector3` for math — adapters convert at the engine boundary.

## 4. Build the Core

```sh
dotnet build src/Unidote.Core/Unidote.Core.csproj -c Release
```

This compiles `src/Unidote.Core/Unidote.Core.csproj` into `bin/Release/netstandard2.1/Unidote.Core.dll`.

## 5. Mirror Core into engine distributions

The Unity and Godot adapter folders pick up Core sources via the sync script.

=== "macOS · Linux · Git Bash"

    ```sh
    scripts/sync-core.sh
    ```

=== "Windows PowerShell"

    ```powershell
    .\scripts\sync-core.ps1 -NoPause
    ```

PowerShell note: the `.ps1` wrappers call the matching Bash scripts, so Git Bash, WSL, or another `bash` on `PATH` is still required.

Output:

```
synced N file(s) from src/Unidote.Core -> Unity, Godot, Godot Sample
```

Re-run any time you add or edit a file in `src/Unidote.Core`.

## 6. Smoke-test an engine sample

- Unity → open `samples/UnidoteUnityDemo/` in Unity 6.4+. The sample carries an embedded copy of `dev.shilogic.unidote` under `Packages/dev.shilogic.unidote/`. Re-run `scripts/sync-core.*` and `scripts/sync-unity-adapter.*` after source changes so the sample stays current.
- Godot → open `samples/UnidoteGodotDemo/project.godot` in Godot 4.6+ (.NET). The csproj references `src/Unidote.Core` directly.

## Install into your own project

- Unity: add `https://github.com/shilo/unidote.git?path=/src/Unidote.Unity` through `Window -> Package Manager -> Add package from git URL`, put the same URL in `Packages/manifest.json`, or download the Unity package zip from <a href="../../../releases">Releases</a> and extract it into `Packages/dev.shilogic.unidote/`.
- Godot: copy `src/Unidote.Godot/addons/Unidote/` into your project's `addons/Unidote/`, or download the Godot addon zip from <a href="../../../releases">Releases</a> and extract it into the project root, then build the C# project once and enable `Unidote` in `Project -> Project Settings -> Plugins`.

If you are using a forked and rebranded scaffold, replace the repo URL and package/addon names with your own values.

## Where to go next

- [Development Workflow](development-workflow.md) — how edits flow between `src/` and `samples/` (forward and reverse sync).
- [Unity Setup](unity-setup.md) — install methods, asmdef layout, and distribution.
- [Godot Setup](godot-setup.md) — install methods, addon layout, and editor registration.
