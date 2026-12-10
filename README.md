# Sınav Gözetmen — Exam Proctor and Room Assignment System

**A web application for planning a faculty's exams: rooms and proctors are assigned to exams, and the rules are enforced inside SQL Server.**

**Database Management Systems term project · Atatürk University · Fall 2026** · ASP.NET Core MVC (.NET 10) · SQL Server 2022

> Work in progress: the database scripts are in place, the web application comes next.

## Layout

| Path | Content |
|---|---|
| `sql/01_Tablolar.sql` | Creates the database and its 13 tables. **Drops an existing `SinavGozetmenDB` first.** |
| `sql/02_Nesneler.sql` | Functions, view, triggers and stored procedures |
| `sql/03_OrnekVeri.sql` | Sample data |
| `sql/04_KuralTestleri.sql` | Tests for rules K6–K11: a violation and a valid case for each |
| `docs/ER_Diyagrami.png` | ER diagram |

Run the scripts in order, 01 to 04.
