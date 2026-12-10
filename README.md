# Sınav Gözetmen — Exam Proctor and Room Assignment System

**A web application for planning a faculty's exams: rooms and proctors are assigned to exams, and the rules are enforced inside SQL Server.**

**Database Management Systems term project · Atatürk University · Fall 2026** · ASP.NET Core MVC (.NET 10) · SQL Server 2022

> Work in progress: the database and all seven screens are in place; the submission package comes next.

## Layout

| Path | Content |
|---|---|
| `sql/01_Tablolar.sql` | Creates the database and its 13 tables. **Drops an existing `SinavGozetmenDB` first.** |
| `sql/02_Nesneler.sql` | Functions, view, triggers and stored procedures |
| `sql/03_OrnekVeri.sql` | Sample data |
| `sql/04_KuralTestleri.sql` | Tests for rules K6–K11: a violation and a valid case for each |
| `web/` | ASP.NET Core MVC application; it calls the database objects and shows their messages |
| `docs/ER_Diyagrami.png` | ER diagram |
| `docs/Proje_Raporu.docx` | Project report (Turkish) |
| `Benioku.txt` | Setup notes and test users (Turkish) |

## Run

1. Run the scripts in `sql/` in order, 01 to 04, on a local SQL Server.
2. `dotnet run --project web`, then open <http://localhost:5080>.

The connection string is in `web/appsettings.json` (local server, Windows authentication).
