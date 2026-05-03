from supabase import create_client, Client

SUPABASE_URL = "https://nhircegwlmzxqqxbdsph.supabase.co" 
SUPABASE_KEY = "sb_publishable_ZUml96qpjGAgQsTnKk3Q1Q_kB2XBZfr" 

supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)

bucket_name = "image1" # Name of the bucket to be created
image_path = "/Users/pranavhemanth/Code/Academics/CC-S6/Lab1/PES1UG23CS433.png"  # Replace with the local image path
image_name = "PES1UG23CS433.png"  # Desired name for the uploaded file

"""
# Step 1: Create a storage bucket
try:
    response = supabase.storage.create_bucket(bucket_name,   
    options={
        "public": True, # Make the bucket public
        "allowed_mime_types": ["image/png"], # Allow only PNG images
        "file_size_limit": 1024*1024, # Limit file size to 1MB
    }
    )
    print(f"Bucket '{bucket_name}' created successfully.")
except Exception as e:
    print(f"Bucket creation error: {e}")
"""
# # Step 2: Upload an image to the bucket
"""
try:
    with open(image_path, 'rb') as f:
        response = supabase.storage.from_(bucket_name).upload(
            file=f, # File object
            path=image_name,  # Name of the file in the bucket
            file_options={"content-type":"image/png","cache-control": "3600", "upsert": "False"}, 
        )
        print(f"Image uploaded successfully: {response}")
except Exception as e:
    print(f"Image upload error: {e}")
"""

# # Step 3: Get the public URL of the image

try:
    public_url =  supabase.storage.from_(bucket_name).get_public_url(
  image_name
)
    print(f"Public URL of the image: {public_url}")
except Exception as e:
    print(f"Error getting public URL: {e}")

