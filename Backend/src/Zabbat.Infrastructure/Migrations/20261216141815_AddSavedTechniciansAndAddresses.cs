using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Zabbat.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddSavedTechniciansAndAddresses : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "CustomerAddresses",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    CustomerProfileId = table.Column<Guid>(type: "uuid", nullable: false),
                    Label = table.Column<string>(type: "character varying(50)", maxLength: 50, nullable: false),
                    Text = table.Column<string>(type: "character varying(300)", maxLength: 300, nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CustomerAddresses", x => x.Id);
                    table.ForeignKey(
                        name: "FK_CustomerAddresses_Customers_CustomerProfileId",
                        column: x => x.CustomerProfileId,
                        principalTable: "Customers",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "CustomerSavedTechnicians",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    CustomerProfileId = table.Column<Guid>(type: "uuid", nullable: false),
                    TechnicianProfileId = table.Column<Guid>(type: "uuid", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CustomerSavedTechnicians", x => x.Id);
                    table.ForeignKey(
                        name: "FK_CustomerSavedTechnicians_Customers_CustomerProfileId",
                        column: x => x.CustomerProfileId,
                        principalTable: "Customers",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_CustomerSavedTechnicians_Technicians_TechnicianProfileId",
                        column: x => x.TechnicianProfileId,
                        principalTable: "Technicians",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_CustomerAddresses_CustomerProfileId_CreatedAt",
                table: "CustomerAddresses",
                columns: new[] { "CustomerProfileId", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_CustomerSavedTechnicians_CustomerProfileId_TechnicianProfil~",
                table: "CustomerSavedTechnicians",
                columns: new[] { "CustomerProfileId", "TechnicianProfileId" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_CustomerSavedTechnicians_TechnicianProfileId",
                table: "CustomerSavedTechnicians",
                column: "TechnicianProfileId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CustomerAddresses");

            migrationBuilder.DropTable(
                name: "CustomerSavedTechnicians");
        }
    }
}
