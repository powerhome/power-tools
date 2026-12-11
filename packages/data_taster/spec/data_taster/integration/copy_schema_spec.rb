# frozen_string_literal: true

require "spec_helper"

RSpec.describe "DataTaster with copy_schema", type: :integration do
  include DatabaseHelper

  let(:output) { DataTaster::DatabaseOutput.new(target_client: dump_db_client, copy_schema: true) }
  let(:yaml_path) { File.join(__dir__, "..", "..", "fixtures", "copy_schema_tables.yml") }

  before do
    setup_source_data
    source_db_client.query("INSERT INTO orders (id, user_id) VALUES (1, 1)")
    source_db_client.query("INSERT INTO schema_migrations (version) VALUES ('20260101000000')")
    DataTaster.reset!
    DataTaster.setup(source: DataTaster::MysqlSource.new(source_client: source_db_client), output: output,
                     list: [yaml_path])
  end

  after do
    %w[widgets _skipped].each do |table|
      source_db_client.query("DROP TABLE IF EXISTS #{table}")
      dump_db_client.query("DROP TABLE IF EXISTS #{table}")
    end
    %w[orders schema_migrations].each { |table| source_db_client.query("TRUNCATE TABLE #{table}") }
    DatabaseSetup.prepare_test_databases!
  end

  def create_table_statement(client, table)
    client.query("SHOW CREATE TABLE #{table}").first["Create Table"].sub(/ AUTO_INCREMENT=\d+/, "")
  end

  def dump_tables
    dump_db_client.query("SHOW TABLES").map { |row| row.values.first }
  end

  # Runs the block on the source right after the sample's first copy of the table
  def after_first_copy_of(table)
    copied = false
    allow(output).to receive(:import_table).and_wrap_original do |original, collection, table_name|
      original.call(collection, table_name)
      next if copied || table_name != table

      copied = true
      yield
    end
  end

  it "creates each target table from the source's definition" do
    dump_db_client.query("ALTER TABLE orders ADD COLUMN stale INT")
    source_db_client.query("CREATE TABLE widgets (id INT PRIMARY KEY, name VARCHAR(20))")
    source_db_client.query("INSERT INTO widgets VALUES (1, 'gear')")

    DataTaster.sample!

    expect(create_table_statement(dump_db_client, "orders")).to eq(create_table_statement(source_db_client, "orders"))
    expect(dump_db_client.query("SELECT id, name FROM widgets").to_a).to eq([{ "id" => 1, "name" => "gear" }])
  end

  it "copies a table again when the source changes it after its first copy" do
    after_first_copy_of("orders") do
      source_db_client.query("ALTER TABLE orders ADD COLUMN status VARCHAR(10) DEFAULT 'new'")
    end

    DataTaster.sample!

    expect(dump_db_client.query("SELECT id, user_id, status FROM orders").to_a)
      .to eq([{ "id" => 1, "user_id" => 1, "status" => "new" }])
  ensure
    source_db_client.query("ALTER TABLE orders DROP COLUMN status")
  end

  it "copies a table the source creates during the sample" do
    after_first_copy_of("users") do
      source_db_client.query("CREATE TABLE widgets (id INT PRIMARY KEY)")
      source_db_client.query("INSERT INTO widgets VALUES (7)")
    end

    DataTaster.sample!

    expect(dump_db_client.query("SELECT id FROM widgets").map { |row| row["id"] }).to eq([7])
  end

  it "drops a table the source drops during the sample" do
    source_db_client.query("CREATE TABLE widgets (id INT PRIMARY KEY)")
    after_first_copy_of("widgets") { source_db_client.query("DROP TABLE widgets") }

    DataTaster.sample!

    expect(dump_tables).not_to include("widgets")
  end

  it "skips views" do
    source_db_client.query("CREATE VIEW user_emails AS SELECT id, email FROM users")

    DataTaster.sample!

    expect(dump_tables).not_to include("user_emails")
  ensure
    source_db_client.query("DROP VIEW IF EXISTS user_emails")
  end

  it "leaves skipped tables dropped" do
    source_db_client.query("CREATE TABLE _skipped (id INT PRIMARY KEY)")

    DataTaster.sample!

    expect(dump_tables).not_to include("_skipped")
  end

  it "copies schema_migrations last" do
    imported = []
    allow(output).to receive(:import_table).and_wrap_original do |original, collection, table_name|
      imported << table_name
      original.call(collection, table_name)
    end

    DataTaster.sample!

    expect(imported.last).to eq("schema_migrations")
    expect(imported.count("schema_migrations")).to eq(1)
    expect(dump_db_client.query("SELECT version FROM schema_migrations").map { |row| row["version"] })
      .to eq(["20260101000000"])
  end
end
