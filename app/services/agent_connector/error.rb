# frozen_string_literal: true

module AgentConnector
  class Error < StandardError
    attr_reader :code

    def initialize(message, code: -32000)
      super(message)
      @code = code
    end
  end
end
