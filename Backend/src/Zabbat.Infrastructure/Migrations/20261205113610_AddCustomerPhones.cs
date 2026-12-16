using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Zabbat.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddCustomerPhones : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "CustomerPhones",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    CustomerProfileId = table.Column<Guid>(type: "uuid", nullable: false),
                    Phone = table.Column<string>(type: "character varying(20)", maxLength: 20, nullable: false),
                    Label = table.Column<string>(type: "character varying(50)", maxLength: 50, nullable: true),
                    IsDefault = table.Column<bool>(type: "boolean", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CustomerPhones", x => x.Id);
                    table.ForeignKey(
                        name: "FK_CustomerPhones_Customers_CustomerProfileId",
                        column: x => x.CustomerProfileId,
                        principalTable: "Customers",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_CustomerPhones_CustomerProfileId_Phone",
                table: "CustomerPhones",
                columns: new[] { "CustomerProfileId", "Phone" },
                unique: true);

            // The old number that lived on the customer is moved into the contact numbers as the default.
            // The script is written twice because the functions differ between Postgres and SQLite
            // (gen_random_uuid/now in Postgres, randomblob/datetime in SQLite).
            var isSqlite = (ActiveProvider ?? string.Empty)
                .Contains("Sqlite", StringComparison.OrdinalIgnoreCase);

            if (isSqlite)
            {
                migrationBuilder.Sql("""
                    INSERT INTO "CustomerPhones" ("Id", "CustomerProfileId", "Phone", "Label", "IsDefault", "CreatedAt")
                    SELECT lower(
                               hex(randomblob(4)) || '-' ||
                               hex(randomblob(2)) || '-4' ||
                               substr(hex(randomblob(2)), 2) || '-' ||
                               substr('89ab', abs(random()) % 4 + 1, 1) ||
                               substr(hex(randomblob(2)), 2) || '-' ||
                               hex(randomblob(6))),
                           "Id", "Phone", 'Mobile', 1, datetime('now')
                    FROM "Customers"
                    WHERE "Phone" IS NOT NULL AND "Phone" <> '';
                    """);
            }
            else
            {
                migrationBuilder.Sql("""
                    INSERT INTO "CustomerPhones" ("Id", "CustomerProfileId", "Phone", "Label", "IsDefault", "CreatedAt")
                    SELECT md5("Id"::text)::uuid, "Id", "Phone", 'Mobile', TRUE, now()
                    FROM "Customers"
                    WHERE "Phone" IS NOT NULL AND "Phone" <> '';
                    """);
            }

            migrationBuilder.DropIndex(
                name: "IX_Customers_Phone",
                table: "Customers");

            migrationBuilder.DropColumn(
                name: "Phone",
                table: "Customers");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CustomerPhones");

            migrationBuilder.AddColumn<string>(
                name: "Phone",
                table: "Customers",
                type: "character varying(20)",
                maxLength: 20,
                nullable: false,
                defaultValue: "");

            migrationBuilder.CreateIndex(
                name: "IX_Customers_Phone",
                table: "Customers",
                column: "Phone");
        }
    }
}
