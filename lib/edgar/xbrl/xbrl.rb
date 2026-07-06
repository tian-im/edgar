# frozen_string_literal: true

require "nokogiri"

module Edgar
  module XBRL
    # Parses XBRL XML documents for financial fact extraction.
    class XBRL
      attr_reader :raw

      def initialize(xml_content)
        @raw = xml_content
        @doc = parse_document(xml_content)
      end

      def context_refs
        @doc.css("context").map do |ctx|
          id = ctx["id"]
          entity = ctx.at_css("entity")
          period = ctx.at_css("period")
          start_el = period&.at_css("startDate")
          end_el = period&.at_css("endDate")
          instant_el = period&.at_css("instant")
          {
            id: id,
            entity: entity&.text&.strip,
            start_date: start_el&.text&.strip,
            end_date: end_el&.text&.strip,
            instant: instant_el&.text&.strip
          }
        end
      end

      def facts
        xbrl_elements = @doc.xpath("//*[local-name() != 'context' and local-name() != 'unit' and local-name() != 'schemaRef' and local-name() != 'linkbaseRef']").select do |el|
          el.namespace&.href&.include?("xbrl")
        end
        xbrl_elements.map do |el|
          {
            name: el.name,
            namespace: el.namespace&.href,
            value: el.text.strip,
            context_ref: el["contextRef"],
            unit_ref: el["unitRef"],
            decimals: el["decimals"],
            signature: el["signature"]
          }
        end
      end

      def units
        @doc.css("unit").map do |u|
          { id: u["id"], measure: u.at_css("measure")&.text&.strip }
        end
      end

      def financial_concepts
        us_gaap_ns = @doc.namespaces.find { |_, v| v&.include?("us-gaap") }
        return [] unless us_gaap_ns

        prefix = us_gaap_ns[0].sub("xmlns:", "")
        @doc.xpath("//#{prefix}:*").map do |el|
          {
            name: el.name,
            value: el.text.strip,
            context_ref: el["contextRef"],
            unit_ref: el["unitRef"]
          }
        end
      end

      def to_s
        "#<XBRL facts=#{facts.length}>"
      end

      private

      def parse_document(content)
        Nokogiri::XML(content) { |config| config.strict.noblanks }
      rescue Nokogiri::XML::SyntaxError
        Nokogiri::XML(content)
      end
    end

    # Parses Inline XBRL (iXBRL) HTML documents with embedded financial facts.
    class InlineXBRL < XBRL
      def facts
        inline_elements = @doc.css("[name]").select do |el|
          el["name"].to_s.include?(":") && el["contextref"]
        end
        inline_elements.map do |el|
          {
            name: el["name"],
            value: el.text.strip,
            context_ref: el["contextref"],
            unit_ref: el["unitref"],
            decimals: el["decimals"],
            format: el["format"],
            scale: el["scale"]
          }
        end
      end

      def context_refs
        @doc.css("context").map do |ctx|
          {
            id: ctx["id"],
            start_date: ctx.at_css("startDate")&.text&.strip,
            end_date: ctx.at_css("endDate")&.text&.strip,
            instant: ctx.at_css("instant")&.text&.strip
          }
        end
      end

      def financial_concepts
        facts.select { |f| f[:name]&.include?("us-gaap") || f[:name]&.include?("dei") }
      end

      private

      def parse_document(content)
        Nokogiri::HTML(content)
      end
    end
  end
end
