require 'json'
require 'minitest/autorun'
require 'open3'
require 'tempfile'
require 'yaml'

class BuildSnapOutputsTest < Minitest::Test
  WORKFLOW = YAML.load_file(File.expand_path('../.github/workflows/build-snap.yml', __dir__))

  def run_step(script, env)
    Tempfile.create('github-output') do |output|
      _, error, status = Open3.capture3(env.merge('GITHUB_OUTPUT' => output.path), 'bash', '-eo', 'pipefail', '-c', script)
      assert status.success?, error

      lines = File.readlines(output.path, chomp: true)
      values = {}
      until lines.empty?
        line = lines.shift
        if (match = /\A([^=]+)<<(.+)\z/.match(line))
          body = []
          body << lines.shift until lines.empty? || lines.first == match[2]
          assert_equal match[2], lines.shift, 'missing output delimiter'
          values[match[1]] = body.join("\n")
        else
          key, value = line.split('=', 2)
          refute_nil value, "invalid output line: #{line}"
          values[key] = value
        end
      end
      values
    end
  end

  def test_runner_outputs_flow_into_result_matrices
    record = WORKFLOW.fetch('jobs').fetch('build').fetch('steps').find { |step| step['id'] == 'record' }.fetch('run')
    collect = WORKFLOW.fetch('jobs').fetch('collect-results').fetch('steps').first.fetch('run')
    cases = [
      ['s390x', 'success', JSON.pretty_generate(%w[self-hosted s390x medium]), 'true'],
      ['ppc64el', 'failure', JSON.pretty_generate(%w[self-hosted ppc64el medium]), 'true'],
      ['arm64', 'success', JSON.generate('ubuntu-26.04-arm'), 'true'],
      ['amd64', 'success', JSON.generate('ubuntu-latest'), 'false']
    ]
    outputs = { 'channel' => 'edge/pr-26' }
    cases.each do |architecture, result, runner, native|
      outputs.merge!(run_step(record, {
        'ARCHITECTURE' => architecture, 'BUILD_RESULT' => result,
        'ARTIFACT_NAME' => "#{architecture}.snap", 'REVISION' => '374',
        'RUNNER' => runner, 'NATIVE_BUILD' => native
      }))
    end

    matrices = run_step(collect, 'BUILD_OUTPUTS' => JSON.generate(outputs)).transform_values { |value| JSON.parse(value) }
    assert_equal %w[amd64 arm64 ppc64el s390x], matrices.fetch('result').map { |entry| entry.fetch('architecture') }.sort
    assert_equal %w[amd64 arm64 s390x], matrices.fetch('successful-result').map { |entry| entry.fetch('architecture') }.sort
    native = matrices.fetch('native-result').to_h { |entry| [entry.fetch('architecture'), entry] }
    assert_equal %w[arm64 s390x], native.keys.sort
    assert_equal %w[self-hosted s390x medium], native.fetch('s390x').fetch('runner')
    assert_equal 'ubuntu-26.04-arm', native.fetch('arm64').fetch('runner')
    assert_equal 's390x.snap', native.fetch('s390x').fetch('artifact-name')
    assert_equal '', matrices.fetch('result').find { |entry| entry['architecture'] == 'amd64' }.fetch('runner')
  end
end
