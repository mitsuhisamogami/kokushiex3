module TopHelper
  def past_exam_coverage(tests)
    years = tests.map { |test| test.year.to_i }
    turns = tests.map(&:turn)
    "#{exam_range(years)}年（第#{exam_range(turns)}回）"
  end

  private

  def exam_range(numbers)
    if numbers.size > 1 && numbers.each_cons(2).all? { |first, second| second == first + 1 }
      "#{numbers.first}〜#{numbers.last}"
    else
      numbers.join('、')
    end
  end
end
