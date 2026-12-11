# frozen_string_literal: true

require "spec_helper"

RSpec.describe DataTaster::MysqlSource do
  include DatabaseHelper

  subject(:source) { described_class.new(source_client: source_db_client) }

  describe "#query" do
    it "delegates to the mysql client" do
      expect(source.query("SELECT 1 AS one").first["one"]).to eq(1)
    end
  end

  describe "#database" do
    it "returns the database from the client connection options" do
      expect(source.database).to eq(source_db_name)
    end
  end

  describe "#table_names" do
    it "lists tables from the source database" do
      expect(source.table_names).to include("users")
    end

    it "leaves out views" do
      source_db_client.query("CREATE VIEW user_emails AS SELECT id, email FROM users")

      expect(source.table_names).not_to include("user_emails")
    ensure
      source_db_client.query("DROP VIEW IF EXISTS user_emails")
    end
  end

  describe "#create_table_statement" do
    it "returns the source table's definition" do
      expect(source.create_table_statement("orders")).to start_with("CREATE TABLE `orders`")
    end
  end

  describe "#insertable_columns" do
    before do
      source_db_client.query(<<~SQL.squish)
        CREATE TABLE generated_columns_probe (
          id INT PRIMARY KEY,
          answer_id INT NULL,
          answer_key BIGINT AS (COALESCE(answer_id, 0)) STORED,
          doubled_id INT AS (id * 2) VIRTUAL,
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
      SQL
    end

    after { source_db_client.query("DROP TABLE IF EXISTS generated_columns_probe") }

    it "lists the table's columns in order, except generated ones" do
      expect(source.insertable_columns("generated_columns_probe")).to eq(%w[id answer_id created_at])
    end

    it "lists the generated columns separately" do
      expect(source.generated_columns("generated_columns_probe")).to eq(%w[answer_key doubled_id])
    end

    it "lists them through a Trilogy client too" do
      trilogy_source = described_class.new(source_client: trilogy_source_db_client)

      expect(trilogy_source.insertable_columns("generated_columns_probe")).to eq(%w[id answer_id created_at])
    end
  end

  context "with a Trilogy client" do
    subject(:source) { described_class.new(source_client: trilogy_source_db_client) }

    it "reads rows as hashes" do
      expect(source.query("SELECT 1 AS one").first["one"]).to eq(1)
    end

    it "returns the database from the client connection options" do
      expect(source.database).to eq(source_db_name)
    end

    it "lists tables from the source database" do
      expect(source.table_names).to include("users")
    end
  end
end
