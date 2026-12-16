using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Zabbat.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddVisitFeeCollected : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<decimal>(
                name: "VisitFeeCollectedAmount",
                table: "ServiceRequests",
                type: "numeric",
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "VisitFeeCollectedAt",
                table: "ServiceRequests",
                type: "timestamp with time zone",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "VisitFeeCollectedAmount",
                table: "ServiceRequests");

            migrationBuilder.DropColumn(
                name: "VisitFeeCollectedAt",
                table: "ServiceRequests");
        }
    }
}
