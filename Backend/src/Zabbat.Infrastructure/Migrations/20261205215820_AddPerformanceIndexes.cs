using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Zabbat.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddPerformanceIndexes : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Composite indexes on the query patterns we actually run:
            // customer requests ordered by date, technician jobs ordered by date, and admin lists by status + date.
            // (Single-column FK indexes already exist because EF creates them automatically.)
            migrationBuilder.CreateIndex(
                name: "IX_ServiceRequests_CustomerProfileId_CreatedAt",
                table: "ServiceRequests",
                columns: new[] { "CustomerProfileId", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_ServiceRequests_TechnicianProfileId_CreatedAt",
                table: "ServiceRequests",
                columns: new[] { "TechnicianProfileId", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_ServiceRequests_Status_CreatedAt",
                table: "ServiceRequests",
                columns: new[] { "Status", "CreatedAt" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_ServiceRequests_CustomerProfileId_CreatedAt",
                table: "ServiceRequests");

            migrationBuilder.DropIndex(
                name: "IX_ServiceRequests_TechnicianProfileId_CreatedAt",
                table: "ServiceRequests");

            migrationBuilder.DropIndex(
                name: "IX_ServiceRequests_Status_CreatedAt",
                table: "ServiceRequests");
        }
    }
}
