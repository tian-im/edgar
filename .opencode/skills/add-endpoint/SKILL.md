# Add API Endpoint

Scaffold a new SEC EDGAR API endpoint following existing patterns.

## Steps

1. **Add URL helper** in `lib/edgar/config.rb`:
   ```ruby
   def self.my_new_url(param)
     "#{SEC_DATA_URL}/path/#{param}.json"
   end
   ```

2. **Create class** in `lib/edgar/my_new_class.rb`:
   ```ruby
   module Edgar
     class MyNewClass
       def initialize(param:)
         @param = param
         @data = fetch_data
       end

       private

       def fetch_data
         url = Config.my_new_url(@param)
         Edgar.http_client.download_json(url)
       rescue => e
         warn "Failed: #{e.message}"
         {}
       end
     end
   end
   ```

3. **Check Zeitwerk**: if class name matches filename (snake_case), autoloading works. Otherwise add inflection in `lib/edgar.rb`.

4. **Wire it up** in existing classes if needed (e.g., add method to `Company` or `Entity`).
