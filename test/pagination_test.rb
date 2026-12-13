# frozen_string_literal: true

require_relative 'support/local_test'

# Consumer control flow must survive the page boundary.
class PaginationTest < LocalTest
  def test_consumer_stop_iteration_propagates
    item = { id: 'one', name: 'Books', country: 'DK', company_no: '1', web_url: 'company' }
    reply(bytes: JSON.generate(data: [item], meta: { last_page: 1 }))
    exhausted = [].each
    assert_raises(StopIteration) { @client.companies.list.each { exhausted.next } }
  end
end
