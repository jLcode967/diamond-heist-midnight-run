# AGENTS.md – AI Coding Agent Instructions & Guidelines

**Project:** Diamond Heist — Midnight Run  
**Team:** DJGames  
**Game Engine:** Godot 4  
**Target Platform:** Windows PC

---

## 👥 Development Team

- **Jiahui Liu (Johnny)**
- **Dev Pawar**

## 🎯 Project Conventions & Standards

- Follow GDScript best practices and maintain efficient real-time gameplay.
- Maintain modular gameplay logic and consistent scene organization.
- Use `DiamondHeist/project.godot` as the active Godot project and `main.tscn` as the active game scene.
- Ensure implementation changes remain consistent with the Scope Statement, Requirements Management Plan, milestone requirements, and approved Change Requests.
- Maintain the distinction between the active game implementation and retained historical prototype.

## 🛡️ Development Rules & Restrictions

- **Scope Control:** Do not introduce additional gameplay features or modify approved requirements without team authorization and applicable sponsor approval.
- **No Breaking Refactors:** Avoid unnecessary architectural changes that could affect verified gameplay functionality.
- **Preserve Stability:** Maintain existing gameplay mechanics, automated regression suites, and verified deployment procedures.
- **Version Control:** Preserve historical commits, milestone tags, backups, and published releases. Do not rewrite published history or replace verified release assets without authorization.
- **Traceability:** Record AI-assisted development activities, implementation outcomes, and verification results in `prompt_log.md` and update `status.md` where applicable.
- **Asset Attribution:** Document external and AI-generated assets in `DiamondHeist/ASSET_CREDITS.md`.
- **Deployment:** Preserve compatibility with the standalone Windows executable, `Play.cmd` launcher, and direct Godot project import.

## 🧪 Testing Instructions

- Run applicable automated verification suites using headless Godot execution (`godot --headless`) before committing gameplay modifications.
- Verify that changes do not introduce regressions in previously implemented functionality.
- Supplement automated testing with graphical inspection, manual gameplay testing, and deployment verification where applicable.
- Report actual verification results, failures, warnings, and outstanding testing activities accurately.

## 📦 Final Release Maintenance

Version `v1.0.0` represents the final delivered product. Subsequent changes should preserve the verified release and remain limited to authorized maintenance, defect corrections, or documentation updates.
