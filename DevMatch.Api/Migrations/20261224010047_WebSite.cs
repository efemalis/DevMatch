using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DevMatch.Api.Migrations
{
    /// <inheritdoc />
    public partial class WebSite : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "WebEvidence",
                columns: table => new
                {
                    UserId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    GitHub = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    CvName = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    ReportJson = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    LogJson = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    StartedAt = table.Column<long>(type: "bigint", nullable: false),
                    IsPublic = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_WebEvidence", x => x.UserId);
                });

            migrationBuilder.CreateTable(
                name: "WebInterviews",
                columns: table => new
                {
                    ApplicationId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    InviteId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    Slots = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    Note = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: false),
                    Declined = table.Column<bool>(type: "bit", nullable: false),
                    Confirmed = table.Column<long>(type: "bigint", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_WebInterviews", x => x.ApplicationId);
                });

            migrationBuilder.CreateTable(
                name: "WebJobDetails",
                columns: table => new
                {
                    JobPostingId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    DetailsJson = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    LangWeight = table.Column<int>(type: "int", nullable: false),
                    ArchWeight = table.Column<int>(type: "int", nullable: false),
                    ActWeight = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_WebJobDetails", x => x.JobPostingId);
                });

            migrationBuilder.CreateTable(
                name: "WebMessages",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ApplicationId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FromCompany = table.Column<bool>(type: "bit", nullable: false),
                    Text = table.Column<string>(type: "nvarchar(4000)", maxLength: 4000, nullable: false),
                    At = table.Column<long>(type: "bigint", nullable: false),
                    Read = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_WebMessages", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "WebNotes",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    CompanyId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    CandidateId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Text = table.Column<string>(type: "nvarchar(2000)", maxLength: 2000, nullable: false),
                    At = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_WebNotes", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "WebNotices",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    UserId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Kind = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    CandidateId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    JobId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    Stage = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    Slot = table.Column<long>(type: "bigint", nullable: true),
                    At = table.Column<long>(type: "bigint", nullable: false),
                    Read = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_WebNotices", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "WebScans",
                columns: table => new
                {
                    UserId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    GitHub = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    CvName = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    ClaimsJson = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    StartedAt = table.Column<long>(type: "bigint", nullable: false),
                    Stage = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    Percent = table.Column<int>(type: "int", nullable: false),
                    LogJson = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    Error = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    ResetAt = table.Column<long>(type: "bigint", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_WebScans", x => x.UserId);
                });

            migrationBuilder.CreateIndex(
                name: "IX_JobApplications_DeveloperId_JobPostingId",
                table: "JobApplications",
                columns: new[] { "DeveloperId", "JobPostingId" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_WebMessages_ApplicationId",
                table: "WebMessages",
                column: "ApplicationId");

            migrationBuilder.CreateIndex(
                name: "IX_WebNotes_CompanyId",
                table: "WebNotes",
                column: "CompanyId");

            migrationBuilder.CreateIndex(
                name: "IX_WebNotices_UserId_At",
                table: "WebNotices",
                columns: new[] { "UserId", "At" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "WebEvidence");

            migrationBuilder.DropTable(
                name: "WebInterviews");

            migrationBuilder.DropTable(
                name: "WebJobDetails");

            migrationBuilder.DropTable(
                name: "WebMessages");

            migrationBuilder.DropTable(
                name: "WebNotes");

            migrationBuilder.DropTable(
                name: "WebNotices");

            migrationBuilder.DropTable(
                name: "WebScans");

            migrationBuilder.DropIndex(
                name: "IX_JobApplications_DeveloperId_JobPostingId",
                table: "JobApplications");
        }
    }
}
