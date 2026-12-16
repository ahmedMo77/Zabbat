using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Zabbat.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddMoneyReconciliation : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "VisitFeeBasis",
                table: "Settings",
                type: "character varying(20)",
                maxLength: 20,
                nullable: false,
                defaultValue: "Fixed");

            migrationBuilder.AddColumn<decimal>(
                name: "CollectedAmount",
                table: "ServiceRequests",
                type: "numeric(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "CollectedAt",
                table: "ServiceRequests",
                type: "timestamp with time zone",
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "ConfirmedAmount",
                table: "ServiceRequests",
                type: "numeric(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "ConfirmedAt",
                table: "ServiceRequests",
                type: "timestamp with time zone",
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "ConflictDelta",
                table: "ServiceRequests",
                type: "numeric(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ConflictReason",
                table: "ServiceRequests",
                type: "character varying(40)",
                maxLength: 40,
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "FinalAmount",
                table: "ServiceRequests",
                type: "numeric(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "QuotedAmount",
                table: "ServiceRequests",
                type: "numeric(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "QuotedAt",
                table: "ServiceRequests",
                type: "timestamp with time zone",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Resolution",
                table: "ServiceRequests",
                type: "character varying(20)",
                maxLength: 20,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "ResolvedAt",
                table: "ServiceRequests",
                type: "timestamp with time zone",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "ResolvedByUserId",
                table: "ServiceRequests",
                type: "uuid",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "TradeVisitFees",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    TradeId = table.Column<Guid>(type: "uuid", nullable: false),
                    Amount = table.Column<decimal>(type: "numeric(18,2)", precision: 18, scale: 2, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_TradeVisitFees", x => x.Id);
                    table.ForeignKey(
                        name: "FK_TradeVisitFees_Trades_TradeId",
                        column: x => x.TradeId,
                        principalTable: "Trades",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_TradeVisitFees_TradeId",
                table: "TradeVisitFees",
                column: "TradeId",
                unique: true);

            // Migrating old data: any request that recorded the amount before the update takes the same value
            // into the new CollectedAmount field, and closed requests also get ConfirmedAmount,
            // so the new review sees the history of old requests instead of them looking empty.
            // This script runs as-is on both Postgres and SQLite (no provider-specific functions).
            migrationBuilder.Sql("""
                UPDATE "ServiceRequests"
                SET "CollectedAmount" = "TotalAmount",
                    "CollectedAt" = COALESCE("PriceSubmittedAt", "CompletedAt", "CreatedAt")
                WHERE "TotalAmount" IS NOT NULL
                  AND "CollectedAmount" IS NULL
                  AND "Status" IN ('AwaitingApproval', 'Completed', 'PriceDisputed', 'Refused');
                """);

            migrationBuilder.Sql("""
                UPDATE "ServiceRequests"
                SET "ConfirmedAmount" = "TotalAmount",
                    "ConfirmedAt" = COALESCE("ClosedAt", "CompletedAt")
                WHERE "Status" = 'Completed'
                  AND "TotalAmount" IS NOT NULL
                  AND "ConfirmedAmount" IS NULL;
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "TradeVisitFees");

            migrationBuilder.DropColumn(
                name: "VisitFeeBasis",
                table: "Settings");

            migrationBuilder.DropColumn(
                name: "CollectedAmount",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "CollectedAt",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "ConfirmedAmount",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "ConfirmedAt",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "ConflictDelta",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "ConflictReason",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "FinalAmount",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "QuotedAmount",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "QuotedAt",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "Resolution",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "ResolvedAt",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "ResolvedByUserId",
                table: "ServiceRequests");
        }
    }
}
