# Licensing and provenance

This file is an inventory of the licensing evidence currently present in this repository. It is not a legal opinion and does not grant rights that the project does not already hold.

## Repository-wide status

There is no repository-root `LICENSE` file. The English and Italian README files previously displayed a CC BY-SA 4.0 badge and described the project as licensed "as the original". That statement is not sufficiently supported by the checked-in licensing evidence and must not be read as a blanket licence for every file in this repository.

The project is derived from [ONElua/AutoPlugin2](https://github.com/ONElua/AutoPlugin2). The upstream repository currently has no `LICENSE`, `COPYING` or `NOTICE` file in its tracked tree and its GitHub repository metadata reports no licence. This does not establish that the upstream code is public domain or that it can be relicensed. Until the original authors' permission or another applicable grant is documented, the licensing status of inherited AutoPlugin2 code and modifications inseparable from it remains **unresolved**.

Do not add a root-level licence that purports to cover the whole repository until this provenance question is resolved.

## Licences explicitly present in the tree

| Component or material | Evidence in repository | Current recorded terms |
|---|---|---|
| UMAO! | `umao/LICENSE` and source notices | GNU GPL version 3 |
| RTLiveArea | `rtlivearea/LICENSE` | GNU GPL version 3 |
| Explorer | `explorer/LICENSE` | GNU GPL version 3 |
| SettingsDeploy | `settingsdeploy/LICENSE` | MIT; its notice also attributes selected VitaDeploy-derived material to SKGleba and includes the upstream MIT notice |
| Tai Zeppelin | `zeppelin/LICENSE` | MIT |
| taiHEN parser test component | `tests/taihen-parser/LICENSE` | MIT, copyright notice for David "Davee" Morgan |
| Bundled Rubik, Exo 2 and JetBrains Mono fonts | `AUTOPLUG2/resources/fonts/LICENSE.txt` and `umao/data/fonts/LICENSE.txt` | SIL Open Font License 1.1 |

The component licence files must remain with their corresponding components and in any packages that convey those components. The above list is not a substitute for checking each source file, binary, asset and dependency.

## Third-party plugins, binaries and assets

The plugin catalogue and `AUTOPLUG2/resources/plugins/` contain works maintained by independent authors. Their permissions and notices are not automatically covered by the licence of AutoPlugin Rt:3. Before redistribution, record for each item:

- upstream project and exact source/release URL;
- author or copyright holder;
- licence file or explicit redistribution permission;
- version and checksum of the redistributed artifact;
- required attribution and any source-code or notice obligations.

An absent licence is **unknown**, not permission to redistribute. Do not infer a licence from a public download link, a GitHub repository, or the fact that a binary is already present in the repository.

## Required resolution before a repository-wide licence can be declared

1. Obtain and preserve a written licence grant or other reliable permission for the inherited ONElua/AutoPlugin2 material, or identify and replace the affected files with independently licensed alternatives.
2. Build a per-file/per-artifact provenance inventory for bundled plugins, companion apps, fonts, graphics and other third-party assets.
3. Check that release VPKs and standalone component packages carry all notices required by their dependencies.
4. Only then choose a root-level licensing arrangement for files whose rights are controlled by the project maintainers, and clearly scope exclusions for separately licensed components and third-party material.

Until these steps are complete, the accurate project-wide status is **mixed and partially unresolved**. The README links here rather than making an unsupported blanket CC BY-SA claim.
